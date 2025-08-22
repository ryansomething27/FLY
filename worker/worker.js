// FLY (Fans Like You) - Cloudflare Worker
// Created by: Kori Willis
// Date: August 21, 2025

import { Hono } from 'hono';
import { cors } from 'hono/cors';
import { jwt } from 'hono/jwt';
import * as jose from 'jose';

// Durable Object for Venue Presence Tracking
export class VenuePresenceDO {
  constructor(state, env) {
    this.state = state;
    this.env = env;
    this.counts = new Map(); // teamId -> count
    this.seen = new Map(); // checkinId -> { teamId, expiryTs }
    
    // Initialize from storage
    this.state.blockConcurrencyWhile(async () => {
      const stored = await this.state.storage.get(['counts', 'seen']);
      if (stored.counts) this.counts = new Map(stored.counts);
      if (stored.seen) this.seen = new Map(stored.seen);
      
      // Schedule periodic sweep
      this.scheduleSweep();
    });
  }

  async scheduleSweep() {
    // Sweep every 30 seconds
    const alarm = Date.now() + 30000;
    await this.state.storage.setAlarm(alarm);
  }

  async alarm() {
    await this.sweep();
    await this.scheduleSweep();
  }

  async fetch(request) {
    const url = new URL(request.url);
    const path = url.pathname;

    if (request.method === 'POST' && path === '/increment') {
      const { teamId, checkinId, ttlMs } = await request.json();
      return Response.json(await this.increment(teamId, checkinId, ttlMs));
    }

    if (request.method === 'POST' && path === '/decrement') {
      const { teamId, checkinId } = await request.json();
      return Response.json(await this.decrement(teamId, checkinId));
    }

    if (request.method === 'GET' && path === '/snapshot') {
      return Response.json(await this.snapshot());
    }

    return new Response('Not found', { status: 404 });
  }

  async increment(teamId, checkinId, ttlMs = 7200000) {
    const expiryTs = Date.now() + ttlMs;
    
    // Check if this checkin already exists
    const existing = this.seen.get(checkinId);
    if (existing) {
      // If switching teams, decrement old team
      if (existing.teamId !== teamId) {
        const oldCount = this.counts.get(existing.teamId) || 0;
        this.counts.set(existing.teamId, Math.max(0, oldCount - 1));
      }
    }
    
    // Update seen map
    this.seen.set(checkinId, { teamId, expiryTs });
    
    // Increment count
    const currentCount = this.counts.get(teamId) || 0;
    this.counts.set(teamId, currentCount + 1);
    
    // Persist state
    await this.persist();
    
    return this.snapshot();
  }

  async decrement(teamId, checkinId) {
    const existing = this.seen.get(checkinId);
    if (!existing) return this.snapshot();
    
    // Remove from seen
    this.seen.delete(checkinId);
    
    // Decrement count
    const currentCount = this.counts.get(teamId) || 0;
    this.counts.set(teamId, Math.max(0, currentCount - 1));
    
    // Clean up zero counts
    if (this.counts.get(teamId) === 0) {
      this.counts.delete(teamId);
    }
    
    // Persist state
    await this.persist();
    
    return this.snapshot();
  }

  async sweep(now = Date.now()) {
    const expired = [];
    
    for (const [checkinId, data] of this.seen.entries()) {
      if (data.expiryTs <= now) {
        expired.push({ checkinId, teamId: data.teamId });
      }
    }
    
    // Process expirations
    for (const { checkinId, teamId } of expired) {
      this.seen.delete(checkinId);
      const count = this.counts.get(teamId) || 0;
      const newCount = Math.max(0, count - 1);
      
      if (newCount === 0) {
        this.counts.delete(teamId);
      } else {
        this.counts.set(teamId, newCount);
      }
    }
    
    if (expired.length > 0) {
      await this.persist();
    }
    
    return { swept: expired.length };
  }

  async snapshot() {
    const byTeam = {};
    let total = 0;
    
    for (const [teamId, count] of this.counts.entries()) {
      byTeam[teamId] = count;
      total += count;
    }
    
    return {
      total,
      byTeam,
      peak: await this.state.storage.get('peak') || total,
      lastUpdated: Date.now()
    };
  }

  async persist() {
    await this.state.storage.put({
      counts: Array.from(this.counts.entries()),
      seen: Array.from(this.seen.entries())
    });
    
    // Update peak if needed
    const total = Array.from(this.counts.values()).reduce((a, b) => a + b, 0);
    const currentPeak = await this.state.storage.get('peak') || 0;
    if (total > currentPeak) {
      await this.state.storage.put('peak', total);
    }
  }
}

// Main Worker
const app = new Hono();

// CORS configuration
app.use('*', cors({
  origin: ['http://localhost:*', 'https://*.firebaseapp.com', 'https://*.web.app'],
  credentials: true,
}));

// Health check
app.get('/health', (c) => {
  return c.json({ 
    status: 'healthy', 
    service: 'fly-worker',
    timestamp: new Date().toISOString() 
  });
});

// Auth endpoints
app.post('/auth/session', async (c) => {
  try {
    const { idToken } = await c.req.json();
    
    if (!idToken) {
      return c.json({ error: 'ID token required' }, 400);
    }
    
    // Verify Firebase ID token
    const firebasePublicKeys = await fetch(
      'https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com'
    ).then(r => r.json());
    
    // Decode and verify the token
    let decodedToken;
    try {
      // This is simplified - in production, use proper JWT verification
      const [header, payload] = idToken.split('.').slice(0, 2);
      decodedToken = JSON.parse(atob(payload));
      
      // Verify basic claims
      if (!decodedToken.aud || decodedToken.aud !== c.env.FIREBASE_PROJECT_ID) {
        throw new Error('Invalid audience');
      }
      
      if (decodedToken.exp * 1000 < Date.now()) {
        throw new Error('Token expired');
      }
    } catch (error) {
      return c.json({ error: 'Invalid token' }, 401);
    }
    
    // Get user data from Firestore
    const userData = await c.env.FIRESTORE.get(`users/${decodedToken.uid}`, 'json');
    
    // Generate Worker JWT
    const workerToken = await new jose.SignJWT({
      userId: decodedToken.uid,
      email: decodedToken.email,
      venueIds: userData?.venueIds || [],
      role: userData?.role || 'user'
    })
      .setProtectedHeader({ alg: 'HS256' })
      .setIssuedAt()
      .setExpirationTime('15m')
      .sign(new TextEncoder().encode(c.env.JWT_SECRET));
    
    // Generate refresh token
    const refreshToken = await new jose.SignJWT({
      userId: decodedToken.uid,
      type: 'refresh'
    })
      .setProtectedHeader({ alg: 'HS256' })
      .setIssuedAt()
      .setExpirationTime('7d')
      .sign(new TextEncoder().encode(c.env.JWT_SECRET));
    
    // Set refresh token as httpOnly cookie
    c.header('Set-Cookie', `refreshToken=${refreshToken}; HttpOnly; Secure; SameSite=Strict; Path=/; Max-Age=604800`);
    
    return c.json({
      token: workerToken,
      expiresIn: 900,
      userId: decodedToken.uid
    });
  } catch (error) {
    console.error('Auth error:', error);
    return c.json({ error: 'Authentication failed' }, 500);
  }
});

// JWT middleware for protected routes
const jwtMiddleware = jwt({
  secret: async (c) => c.env.JWT_SECRET,
});

// Venue endpoints
app.get('/venues/nearby', async (c) => {
  try {
    const { lat, lng, radiusKm = '5', teamId } = c.req.query();
    
    if (!lat || !lng) {
      return c.json({ error: 'lat and lng required' }, 400);
    }
    
    const latitude = parseFloat(lat);
    const longitude = parseFloat(lng);
    const radius = parseFloat(radiusKm);
    
    // Get venues from Firestore (simplified - would use geohashing in production)
    const venuesData = await c.env.FIRESTORE.get('venues', 'json') || [];
    
    // Calculate distances and filter
    const nearbyVenues = venuesData
      .map(venue => {
        const distance = haversineDistance(
          latitude, longitude,
          venue.geo.lat, venue.geo.lng
        );
        return { ...venue, distanceKm: distance };
      })
      .filter(v => v.distanceKm <= radius)
      .sort((a, b) => {
        // Partner venues first
        if (a.isPartner !== b.isPartner) {
          return b.isPartner ? 1 : -1;
        }
        return a.distanceKm - b.distanceKm;
      });
    
    // Get live presence data for each venue
    const venuesWithPresence = await Promise.all(
      nearbyVenues.map(async (venue) => {
        try {
          const doId = c.env.VENUE_PRESENCE.idFromName(venue.id);
          const stub = c.env.VENUE_PRESENCE.get(doId);
          const response = await stub.fetch('http://do/snapshot');
          const presence = await response.json();
          
          return {
            ...venue,
            live: {
              total: presence.total,
              team: teamId ? (presence.byTeam[teamId] || 0) : null
            }
          };
        } catch (error) {
          return {
            ...venue,
            live: { total: 0, team: 0 }
          };
        }
      })
    );
    
    // Calculate hotness score
    const venuesWithScore = venuesWithPresence.map(venue => {
      const currentCheckins = venue.live.total;
      const venueScore = venue.rating || 3.5;
      const isPartnerBonus = venue.isPartner ? 10 : 0;
      
      // Hotness formula: w1*current + w2*rating + w3*partner
      const hotScore = (currentCheckins * 5) + (venueScore * 2) + isPartnerBonus;
      
      return { ...venue, hotScore };
    });
    
    // Sort by hotness
    venuesWithScore.sort((a, b) => b.hotScore - a.hotScore);
    
    return c.json({
      venues: venuesWithScore,
      total: venuesWithScore.length,
      radius: radius
    });
  } catch (error) {
    console.error('Venue search error:', error);
    return c.json({ error: 'Failed to search venues' }, 500);
  }
});

app.post('/venues', jwtMiddleware, async (c) => {
  try {
    const payload = c.get('jwtPayload');
    
    // Check if user can create venues
    if (payload.role !== 'venue_creator' && payload.role !== 'admin') {
      return c.json({ error: 'Unauthorized' }, 403);
    }
    
    const venue = await c.req.json();
    
    // Validate required fields
    if (!venue.name || !venue.address) {
      return c.json({ error: 'Name and address required' }, 400);
    }
    
    // Geocode address (simplified - would use Google Maps API)
    const geo = await geocodeAddress(venue.address, c.env);
    
    const venueId = crypto.randomUUID();
    const venueData = {
      id: venueId,
      name: venue.name,
      address: venue.address,
      geo: geo,
      placeId: venue.placeId || null,
      isPartner: true,
      stripeCustomerId: null,
      amenities: venue.amenities || [],
      officialTeamTags: venue.officialTeamTags || [],
      status: 'active',
      photos: venue.photos || [],
      createdAt: new Date().toISOString(),
      createdBy: payload.userId
    };
    
    // Save to Firestore
    await c.env.FIRESTORE.put(`venues/${venueId}`, JSON.stringify(venueData));
    
    // Add creator as admin
    await c.env.FIRESTORE.put(
      `venues/${venueId}/admins/${payload.userId}`,
      JSON.stringify({ addedAt: new Date().toISOString() })
    );
    
    return c.json(venueData, 201);
  } catch (error) {
    console.error('Venue creation error:', error);
    return c.json({ error: 'Failed to create venue' }, 500);
  }
});

// Event endpoints
app.get('/events/upcoming', async (c) => {
  try {
    const { teamId, lat, lng, radiusKm = '10' } = c.req.query();
    
    if (!teamId) {
      return c.json({ error: 'teamId required' }, 400);
    }
    
    // Get events from Firestore
    const now = new Date().toISOString();
    const eventsData = await c.env.FIRESTORE.get('events', 'json') || [];
    
    // Filter by team and time
    const upcomingEvents = eventsData.filter(event => 
      event.teamId === teamId &&
      event.startTime > now &&
      event.visibility === 'public'
    );
    
    // If location provided, filter by distance
    if (lat && lng) {
      const latitude = parseFloat(lat);
      const longitude = parseFloat(lng);
      const radius = parseFloat(radiusKm);
      
      // Get venue locations
      const venueIds = [...new Set(upcomingEvents.map(e => e.venueId))];
      const venues = await Promise.all(
        venueIds.map(id => c.env.FIRESTORE.get(`venues/${id}`, 'json'))
      );
      
      const venueMap = new Map(venues.map(v => [v.id, v]));
      
      // Filter by distance
      const nearbyEvents = upcomingEvents.filter(event => {
        const venue = venueMap.get(event.venueId);
        if (!venue) return false;
        
        const distance = haversineDistance(
          latitude, longitude,
          venue.geo.lat, venue.geo.lng
        );
        
        return distance <= radius;
      });
      
      return c.json({
        events: nearbyEvents.sort((a, b) => 
          new Date(a.startTime) - new Date(b.startTime)
        ),
        total: nearbyEvents.length
      });
    }
    
    return c.json({
      events: upcomingEvents.sort((a, b) => 
        new Date(a.startTime) - new Date(b.startTime)
      ),
      total: upcomingEvents.length
    });
  } catch (error) {
    console.error('Event search error:', error);
    return c.json({ error: 'Failed to search events' }, 500);
  }
});

app.post('/events', jwtMiddleware, async (c) => {
  try {
    const payload = c.get('jwtPayload');
    const event = await c.req.json();
    
    // Validate venue admin
    if (!payload.venueIds?.includes(event.venueId)) {
      return c.json({ error: 'Not authorized for this venue' }, 403);
    }
    
    // Validate required fields
    if (!event.teamId || !event.venueId || !event.startTime) {
      return c.json({ error: 'teamId, venueId, and startTime required' }, 400);
    }
    
    // Create dedupe key
    const dedupeKey = `${event.venueId}_${event.teamId}_${event.startTime}`;
    const eventId = crypto.randomUUID();
    
    const eventData = {
      id: eventId,
      teamId: event.teamId,
      league: event.league || 'NFL',
      startTime: event.startTime,
      endTime: event.endTime || null,
      venueId: event.venueId,
      title: event.title || 'Watch Party',
      source: 'venue_admin',
      visibility: event.visibility || 'public',
      maxCapacity: event.maxCapacity || null,
      dedupeKey: dedupeKey,
      createdAt: new Date().toISOString(),
      createdBy: payload.userId
    };
    
    // Check for duplicates
    const existing = await c.env.FIRESTORE.get(`event_dedupes/${dedupeKey}`, 'json');
    if (existing) {
      return c.json({ error: 'Event already exists', existingId: existing.eventId }, 409);
    }
    
    // Save event
    await c.env.FIRESTORE.put(`events/${eventId}`, JSON.stringify(eventData));
    await c.env.FIRESTORE.put(
      `event_dedupes/${dedupeKey}`,
      JSON.stringify({ eventId, createdAt: eventData.createdAt })
    );
    
    return c.json(eventData, 201);
  } catch (error) {
    console.error('Event creation error:', error);
    return c.json({ error: 'Failed to create event' }, 500);
  }
});

// Presence endpoint
app.get('/presence/venue/:venueId', async (c) => {
  try {
    const venueId = c.req.param('venueId');
    const teamId = c.req.query('teamId');
    
    const doId = c.env.VENUE_PRESENCE.idFromName(venueId);
    const stub = c.env.VENUE_PRESENCE.get(doId);
    const response = await stub.fetch('http://do/snapshot');
    const presence = await response.json();
    
    const result = {
      venueId,
      total: presence.total,
      byTeam: presence.byTeam,
      peak: presence.peak,
      lastUpdated: presence.lastUpdated
    };
    
    if (teamId) {
      result.teamCount = presence.byTeam[teamId] || 0;
    }
    
    return c.json(result);
  } catch (error) {
    console.error('Presence fetch error:', error);
    return c.json({ error: 'Failed to get presence data' }, 500);
  }
});

// Check-in endpoints
app.post('/checkin', jwtMiddleware, async (c) => {
  try {
    const payload = c.get('jwtPayload');
    const { venueId, eventId, teamId } = await c.req.json();
    
    if (!venueId || !teamId) {
      return c.json({ error: 'venueId and teamId required' }, 400);
    }
    
    const checkinId = `${payload.userId}_${venueId}_${Date.now()}`;
    const expiresAt = new Date(Date.now() + 7200000); // 2 hours
    
    const checkinData = {
      id: checkinId,
      userId: payload.userId,
      venueId,
      eventId: eventId || null,
      teamId,
      state: 'active',
      expiresAt: expiresAt.toISOString(),
      deviceHash: c.req.header('X-Device-Hash') || null,
      createdAt: new Date().toISOString()
    };
    
    // Save to Firestore
    await c.env.FIRESTORE.put(`checkins/${checkinId}`, JSON.stringify(checkinData));
    
    // Update Durable Object
    const doId = c.env.VENUE_PRESENCE.idFromName(venueId);
    const stub = c.env.VENUE_PRESENCE.get(doId);
    await stub.fetch('http://do/increment', {
      method: 'POST',
      body: JSON.stringify({
        teamId,
        checkinId,
        ttlMs: 7200000
      })
    });
    
    return c.json(checkinData, 201);
  } catch (error) {
    console.error('Check-in error:', error);
    return c.json({ error: 'Failed to check in' }, 500);
  }
});

app.post('/checkout', jwtMiddleware, async (c) => {
  try {
    const payload = c.get('jwtPayload');
    const { checkinId } = await c.req.json();
    
    if (!checkinId) {
      return c.json({ error: 'checkinId required' }, 400);
    }
    
    // Get checkin data
    const checkinData = await c.env.FIRESTORE.get(`checkins/${checkinId}`, 'json');
    
    if (!checkinData) {
      return c.json({ error: 'Check-in not found' }, 404);
    }
    
    if (checkinData.userId !== payload.userId) {
      return c.json({ error: 'Unauthorized' }, 403);
    }
    
    // Update state
    checkinData.state = 'ended';
    checkinData.endedAt = new Date().toISOString();
    
    await c.env.FIRESTORE.put(`checkins/${checkinId}`, JSON.stringify(checkinData));
    
    // Update Durable Object
    const doId = c.env.VENUE_PRESENCE.idFromName(checkinData.venueId);
    const stub = c.env.VENUE_PRESENCE.get(doId);
    await stub.fetch('http://do/decrement', {
      method: 'POST',
      body: JSON.stringify({
        teamId: checkinData.teamId,
        checkinId
      })
    });
    
    return c.json({ message: 'Checked out successfully' });
  } catch (error) {
    console.error('Check-out error:', error);
    return c.json({ error: 'Failed to check out' }, 500);
  }
});

// Helper functions
function haversineDistance(lat1, lon1, lat2, lon2) {
  const R = 6371; // Earth's radius in km
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  
  const a = 
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) *
    Math.sin(dLon / 2) * Math.sin(dLon / 2);
  
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return R * c;
}

function toRad(deg) {
  return deg * (Math.PI / 180);
}

async function geocodeAddress(address, env) {
  // In production, use Google Maps Geocoding API
  // For now, return mock coordinates
  return {
    lat: 40.7128 + (Math.random() - 0.5) * 0.1,
    lng: -74.0060 + (Math.random() - 0.5) * 0.1,
    geohash: 'dr5regw3pg' // Would calculate real geohash
  };
}

export default {
  fetch: app.fetch,
  VenuePresenceDO
};
