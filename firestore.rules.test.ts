/**
 * Firestore Security Rules Test Suite
 * 
 * Run with: firebase emulators:exec --only firestore "npm test"
 * Or use: firebase emulators:start --only firestore
 * Then run: npm test
 */

import { initializeTestEnvironment, RulesTestEnvironment } from '@firebase/rules-unit-testing';
import { getFirestore, connectFirestoreEmulator } from 'firebase/firestore';
import { getAuth, connectAuthEmulator } from 'firebase/auth';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';

let testEnv: RulesTestEnvironment;
let aliceDb: any;
let bobDb: any;
let charlieDb: any;
let unauthenticatedDb: any;

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'copilot-test',
    firestore: {
      rules: require('./firestore.rules'),
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  
  // Create test users
  aliceDb = testEnv.authenticatedContext('alice', { email: 'alice@test.com' });
  bobDb = testEnv.authenticatedContext('bob', { email: 'bob@test.com' });
  charlieDb = testEnv.authenticatedContext('charlie', { email: 'charlie@test.com' });
  unauthenticatedDb = testEnv.unauthenticatedContext();
});

afterAll(async () => {
  await testEnv.cleanup();
});

describe('Users Collection', () => {
  describe('Read Access', () => {
    test('anyone can read user profiles', async () => {
      await aliceDb.firestore().collection('users').doc('alice').set({
        id: 'alice',
        name: 'Alice',
        phone: '+1234567890',
      });
      
      await assertSucceeds(
        unauthenticatedDb.firestore().collection('users').doc('alice').get()
      );
    });

    test('users can read their own profile', async () => {
      await aliceDb.firestore().collection('users').doc('alice').set({
        id: 'alice',
        name: 'Alice',
        phone: '+1234567890',
      });
      
      await assertSucceeds(
        aliceDb.firestore().collection('users').doc('alice').get()
      );
    });
  });

  describe('Create Access', () => {
    test('users can create their own profile', async () => {
      await assertSucceeds(
        aliceDb.firestore().collection('users').doc('alice').set({
          id: 'alice',
          name: 'Alice',
          phone: '+1234567890',
        })
      );
    });

    test('users cannot create profile for another user', async () => {
      await assertFails(
        aliceDb.firestore().collection('users').doc('bob').set({
          id: 'bob',
          name: 'Bob',
          phone: '+1234567891',
        })
      );
    });

    test('users cannot create profile without required fields', async () => {
      await assertFails(
        aliceDb.firestore().collection('users').doc('alice').set({
          id: 'alice',
          name: 'Alice',
          // Missing phone
        })
      );
    });
  });

  describe('Update Access', () => {
    beforeEach(async () => {
      await aliceDb.firestore().collection('users').doc('alice').set({
        id: 'alice',
        name: 'Alice',
        phone: '+1234567890',
      });
    });

    test('users can update their own profile', async () => {
      await assertSucceeds(
        aliceDb.firestore().collection('users').doc('alice').update({
          name: 'Alice Updated',
        })
      );
    });

    test('users cannot update another user\'s profile', async () => {
      await assertFails(
        bobDb.firestore().collection('users').doc('alice').update({
          name: 'Hacked',
        })
      );
    });

    test('users cannot change their user ID', async () => {
      await assertFails(
        aliceDb.firestore().collection('users').doc('alice').update({
          id: 'alice2',
        })
      );
    });
  });

  describe('Notifications Subcollection', () => {
    beforeEach(async () => {
      await aliceDb.firestore().collection('users').doc('alice').set({
        id: 'alice',
        name: 'Alice',
        phone: '+1234567890',
      });
    });

    test('users can read their own notifications', async () => {
      // Create notification via admin (simulating server-side)
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await context.firestore()
          .collection('users').doc('alice')
          .collection('notifications').doc('notif1').set({
            id: 'notif1',
            title: 'Test',
            body: 'Test body',
            read: false,
            createdAt: new Date(),
          });
      });

      await assertSucceeds(
        aliceDb.firestore()
          .collection('users').doc('alice')
          .collection('notifications').doc('notif1').get()
      );
    });

    test('users cannot read other users\' notifications', async () => {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await context.firestore()
          .collection('users').doc('alice')
          .collection('notifications').doc('notif1').set({
            id: 'notif1',
            title: 'Test',
            body: 'Test body',
            read: false,
            createdAt: new Date(),
          });
      });

      await assertFails(
        bobDb.firestore()
          .collection('users').doc('alice')
          .collection('notifications').doc('notif1').get()
      );
    });

    test('users cannot create notifications directly', async () => {
      await assertFails(
        aliceDb.firestore()
          .collection('users').doc('alice')
          .collection('notifications').doc('notif1').set({
            id: 'notif1',
            title: 'Test',
            body: 'Test body',
            read: false,
            createdAt: new Date(),
          })
      );
    });

    test('users can update notification read status', async () => {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await context.firestore()
          .collection('users').doc('alice')
          .collection('notifications').doc('notif1').set({
            id: 'notif1',
            title: 'Test',
            body: 'Test body',
            read: false,
            createdAt: new Date(),
          });
      });

      await assertSucceeds(
        aliceDb.firestore()
          .collection('users').doc('alice')
          .collection('notifications').doc('notif1').update({
            read: true,
          })
      );
    });
  });
});

describe('Rides Collection', () => {
  describe('Read Access', () => {
    test('anyone can read rides', async () => {
      await aliceDb.firestore().collection('rides').doc('ride1').set({
        id: 'ride1',
        driverId: 'alice',
        driverName: 'Alice',
        departureCity: 'City A',
        destinationCity: 'City B',
        date: new Date(),
        time: '10:00',
        availableSeats: 4,
        pricePerSeat: 100,
      });

      await assertSucceeds(
        unauthenticatedDb.firestore().collection('rides').doc('ride1').get()
      );
    });
  });

  describe('Create Access', () => {
    test('authenticated users can create rides with valid data', async () => {
      await assertSucceeds(
        aliceDb.firestore().collection('rides').doc('ride1').set({
          id: 'ride1',
          driverId: 'alice',
          driverName: 'Alice',
          departureCity: 'City A',
          destinationCity: 'City B',
          date: new Date(),
          time: '10:00',
          availableSeats: 4,
          pricePerSeat: 100,
        })
      );
    });

    test('users cannot create rides for other drivers', async () => {
      await assertFails(
        aliceDb.firestore().collection('rides').doc('ride1').set({
          id: 'ride1',
          driverId: 'bob', // Alice trying to create ride for Bob
          driverName: 'Bob',
          departureCity: 'City A',
          destinationCity: 'City B',
          date: new Date(),
          time: '10:00',
          availableSeats: 4,
          pricePerSeat: 100,
        })
      );
    });

    test('users cannot create rides without required fields', async () => {
      await assertFails(
        aliceDb.firestore().collection('rides').doc('ride1').set({
          id: 'ride1',
          driverId: 'alice',
          // Missing required fields
        })
      );
    });

    test('users cannot create rides with invalid seat count', async () => {
      await assertFails(
        aliceDb.firestore().collection('rides').doc('ride1').set({
          id: 'ride1',
          driverId: 'alice',
          driverName: 'Alice',
          departureCity: 'City A',
          destinationCity: 'City B',
          date: new Date(),
          time: '10:00',
          availableSeats: 0, // Invalid: must be > 0
          pricePerSeat: 100,
        })
      );
    });
  });

  describe('Update Access', () => {
    beforeEach(async () => {
      await aliceDb.firestore().collection('rides').doc('ride1').set({
        id: 'ride1',
        driverId: 'alice',
        driverName: 'Alice',
        departureCity: 'City A',
        destinationCity: 'City B',
        date: new Date(),
        time: '10:00',
        availableSeats: 4,
        pricePerSeat: 100,
      });
    });

    test('driver can update their own ride', async () => {
      await assertSucceeds(
        aliceDb.firestore().collection('rides').doc('ride1').update({
          availableSeats: 3,
        })
      );
    });

    test('users cannot update other drivers\' rides', async () => {
      await assertFails(
        bobDb.firestore().collection('rides').doc('ride1').update({
          availableSeats: 3,
        })
      );
    });

    test('driver cannot change driverId', async () => {
      await assertFails(
        aliceDb.firestore().collection('rides').doc('ride1').update({
          driverId: 'bob',
        })
      );
    });
  });

  describe('Activity Logs Subcollection', () => {
    beforeEach(async () => {
      await aliceDb.firestore().collection('rides').doc('ride1').set({
        id: 'ride1',
        driverId: 'alice',
        driverName: 'Alice',
        departureCity: 'City A',
        destinationCity: 'City B',
        date: new Date(),
        time: '10:00',
        availableSeats: 4,
        pricePerSeat: 100,
        booked_passengers: [],
      });
    });

    test('driver can read activity logs', async () => {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await context.firestore()
          .collection('rides').doc('ride1')
          .collection('activity_logs').doc('log1').set({
            id: 'log1',
            rideId: 'ride1',
            type: 'booking_requested',
            timestamp: new Date(),
            description: 'Test log',
          });
      });

      await assertSucceeds(
        aliceDb.firestore()
          .collection('rides').doc('ride1')
          .collection('activity_logs').doc('log1').get()
      );
    });

    test('authenticated users can create activity logs', async () => {
      await assertSucceeds(
        aliceDb.firestore()
          .collection('rides').doc('ride1')
          .collection('activity_logs').doc('log1').set({
            id: 'log1',
            rideId: 'ride1',
            type: 'booking_requested',
            timestamp: new Date(),
            description: 'Test log',
          })
      );
    });

    test('activity logs cannot be updated', async () => {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await context.firestore()
          .collection('rides').doc('ride1')
          .collection('activity_logs').doc('log1').set({
            id: 'log1',
            rideId: 'ride1',
            type: 'booking_requested',
            timestamp: new Date(),
            description: 'Test log',
          });
      });

      await assertFails(
        aliceDb.firestore()
          .collection('rides').doc('ride1')
          .collection('activity_logs').doc('log1').update({
            description: 'Modified',
          })
      );
    });
  });
});

describe('Bookings Collection', () => {
  beforeEach(async () => {
    // Create a ride
    await aliceDb.firestore().collection('rides').doc('ride1').set({
      id: 'ride1',
      driverId: 'alice',
      driverName: 'Alice',
      departureCity: 'City A',
      destinationCity: 'City B',
      date: new Date(),
      time: '10:00',
      availableSeats: 4,
      pricePerSeat: 100,
    });
  });

  describe('Create Access', () => {
    test('passengers can create booking requests', async () => {
      await assertSucceeds(
        bobDb.firestore().collection('bookings').doc('booking1').set({
          id: 'booking1',
          rideId: 'ride1',
          passengerId: 'bob',
          driverId: 'alice',
          passengerName: 'Bob',
          seatsBooked: 2,
          totalPrice: 200,
          status: 'pending',
        })
      );
    });

    test('users cannot create bookings for other passengers', async () => {
      await assertFails(
        bobDb.firestore().collection('bookings').doc('booking1').set({
          id: 'booking1',
          rideId: 'ride1',
          passengerId: 'charlie', // Bob trying to create booking for Charlie
          driverId: 'alice',
          passengerName: 'Charlie',
          seatsBooked: 2,
          totalPrice: 200,
          status: 'pending',
        })
      );
    });

    test('bookings must have required fields', async () => {
      await assertFails(
        bobDb.firestore().collection('bookings').doc('booking1').set({
          id: 'booking1',
          rideId: 'ride1',
          passengerId: 'bob',
          // Missing required fields
        })
      );
    });

    test('bookings must be created with status pending', async () => {
      await assertFails(
        bobDb.firestore().collection('bookings').doc('booking1').set({
          id: 'booking1',
          rideId: 'ride1',
          passengerId: 'bob',
          driverId: 'alice',
          passengerName: 'Bob',
          seatsBooked: 2,
          totalPrice: 200,
          status: 'confirmed', // Invalid: must be 'pending'
        })
      );
    });
  });

  describe('Read Access', () => {
    beforeEach(async () => {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await context.firestore().collection('bookings').doc('booking1').set({
          id: 'booking1',
          rideId: 'ride1',
          passengerId: 'bob',
          driverId: 'alice',
          passengerName: 'Bob',
          seatsBooked: 2,
          totalPrice: 200,
          status: 'pending',
        });
      });
    });

    test('passenger can read their own booking', async () => {
      await assertSucceeds(
        bobDb.firestore().collection('bookings').doc('booking1').get()
      );
    });

    test('driver can read bookings for their ride', async () => {
      await assertSucceeds(
        aliceDb.firestore().collection('bookings').doc('booking1').get()
      );
    });

    test('other users cannot read bookings', async () => {
      await assertFails(
        charlieDb.firestore().collection('bookings').doc('booking1').get()
      );
    });
  });

  describe('Update Access', () => {
    beforeEach(async () => {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await context.firestore().collection('bookings').doc('booking1').set({
          id: 'booking1',
          rideId: 'ride1',
          passengerId: 'bob',
          driverId: 'alice',
          passengerName: 'Bob',
          seatsBooked: 2,
          totalPrice: 200,
          status: 'pending',
        });
      });
    });

    test('driver can update booking status', async () => {
      await assertSucceeds(
        aliceDb.firestore().collection('bookings').doc('booking1').update({
          status: 'confirmed',
        })
      );
    });

    test('passenger cannot change critical fields', async () => {
      await assertFails(
        bobDb.firestore().collection('bookings').doc('booking1').update({
          passengerId: 'charlie', // Cannot change passengerId
        })
      );
    });

    test('cannot change seatsBooked', async () => {
      await assertFails(
        bobDb.firestore().collection('bookings').doc('booking1').update({
          seatsBooked: 3, // Cannot change seatsBooked
        })
      );
    });
  });
});

describe('Live Locations Collection', () => {
  beforeEach(async () => {
    // Create a ride with confirmed passenger
    await aliceDb.firestore().collection('rides').doc('ride1').set({
      id: 'ride1',
      driverId: 'alice',
      driverName: 'Alice',
      departureCity: 'City A',
      destinationCity: 'City B',
      date: new Date(),
      time: '10:00',
      availableSeats: 4,
      pricePerSeat: 100,
      booked_passengers: [
        {
          passenger_id: 'bob',
          passenger_name: 'Bob',
          booking_id: 'booking1',
          booking_status: 'confirmed',
        },
      ],
    });
  });

  describe('Create Access', () => {
    test('driver can create live location document', async () => {
      await assertSucceeds(
        aliceDb.firestore().collection('live_locations').doc('ride1').set({
          ride_id: 'ride1',
          driver_id: 'alice',
          passenger_ids: ['bob'],
          is_sharing_active: true,
        })
      );
    });

    test('passenger cannot create live location document', async () => {
      await assertFails(
        bobDb.firestore().collection('live_locations').doc('ride1').set({
          ride_id: 'ride1',
          driver_id: 'alice',
          passenger_ids: ['bob'],
          is_sharing_active: true,
        })
      );
    });

    test('live location must have required fields', async () => {
      await assertFails(
        aliceDb.firestore().collection('live_locations').doc('ride1').set({
          ride_id: 'ride1',
          driver_id: 'alice',
          // Missing required fields
        })
      );
    });
  });

  describe('Read Access', () => {
    beforeEach(async () => {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await context.firestore().collection('live_locations').doc('ride1').set({
          ride_id: 'ride1',
          driver_id: 'alice',
          passenger_ids: ['bob'],
          is_sharing_active: true,
        });
      });
    });

    test('driver can read their own live location', async () => {
      await assertSucceeds(
        aliceDb.firestore().collection('live_locations').doc('ride1').get()
      );
    });

    test('confirmed passenger can read live location', async () => {
      await assertSucceeds(
        bobDb.firestore().collection('live_locations').doc('ride1').get()
      );
    });

    test('unconfirmed user cannot read live location', async () => {
      await assertFails(
        charlieDb.firestore().collection('live_locations').doc('ride1').get()
      );
    });
  });

  describe('Update Access', () => {
    beforeEach(async () => {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await context.firestore().collection('live_locations').doc('ride1').set({
          ride_id: 'ride1',
          driver_id: 'alice',
          passenger_ids: ['bob'],
          is_sharing_active: true,
        });
      });
    });

    test('driver can update their own live location', async () => {
      await assertSucceeds(
        aliceDb.firestore().collection('live_locations').doc('ride1').update({
          is_sharing_active: false,
        })
      );
    });

    test('passenger cannot update live location', async () => {
      await assertFails(
        bobDb.firestore().collection('live_locations').doc('ride1').update({
          is_sharing_active: false,
        })
      );
    });

    test('driver cannot change driver_id', async () => {
      await assertFails(
        aliceDb.firestore().collection('live_locations').doc('ride1').update({
          driver_id: 'bob',
        })
      );
    });
  });
});

describe('Edge Cases', () => {
  test('unauthenticated users cannot create any documents', async () => {
    await assertFails(
      unauthenticatedDb.firestore().collection('rides').doc('ride1').set({
        id: 'ride1',
        driverId: 'alice',
        driverName: 'Alice',
        departureCity: 'City A',
        destinationCity: 'City B',
        date: new Date(),
        time: '10:00',
        availableSeats: 4,
        pricePerSeat: 100,
      })
    );
  });

  test('null values are handled correctly', async () => {
    await assertFails(
      aliceDb.firestore().collection('rides').doc('ride1').set({
        id: 'ride1',
        driverId: 'alice',
        driverName: null, // Invalid: required field cannot be null
        departureCity: 'City A',
        destinationCity: 'City B',
        date: new Date(),
        time: '10:00',
        availableSeats: 4,
        pricePerSeat: 100,
      })
    );
  });
});

