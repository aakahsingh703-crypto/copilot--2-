/**
 * Firestore Security Rules Test Suite (JavaScript version)
 * 
 * To run tests:
 * 1. Install dependencies: npm install --save-dev @firebase/rules-unit-testing
 * 2. Start emulator: firebase emulators:start --only firestore
 * 3. Run tests: npm test
 * 
 * Or use: firebase emulators:exec --only firestore "npm test"
 */

const { initializeTestEnvironment, RulesTestEnvironment } = require('@firebase/rules-unit-testing');
const { getFirestore } = require('firebase/firestore');

let testEnv;
let aliceDb, bobDb, charlieDb, unauthenticatedDb;

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'copilot-test',
    firestore: {
      rules: require('fs').readFileSync('firestore.rules', 'utf8'),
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
      
      await expect(
        unauthenticatedDb.firestore().collection('users').doc('alice').get()
      ).resolves.not.toThrow();
    });

    test('users can read their own profile', async () => {
      await aliceDb.firestore().collection('users').doc('alice').set({
        id: 'alice',
        name: 'Alice',
        phone: '+1234567890',
      });
      
      await expect(
        aliceDb.firestore().collection('users').doc('alice').get()
      ).resolves.not.toThrow();
    });
  });

  describe('Create Access', () => {
    test('users can create their own profile', async () => {
      await expect(
        aliceDb.firestore().collection('users').doc('alice').set({
          id: 'alice',
          name: 'Alice',
          phone: '+1234567890',
        })
      ).resolves.not.toThrow();
    });

    test('users cannot create profile for another user', async () => {
      await expect(
        aliceDb.firestore().collection('users').doc('bob').set({
          id: 'bob',
          name: 'Bob',
          phone: '+1234567891',
        })
      ).rejects.toThrow();
    });

    test('users cannot create profile without required fields', async () => {
      await expect(
        aliceDb.firestore().collection('users').doc('alice').set({
          id: 'alice',
          name: 'Alice',
          // Missing phone
        })
      ).rejects.toThrow();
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
      await expect(
        aliceDb.firestore().collection('users').doc('alice').update({
          name: 'Alice Updated',
        })
      ).resolves.not.toThrow();
    });

    test('users cannot update another user\'s profile', async () => {
      await expect(
        bobDb.firestore().collection('users').doc('alice').update({
          name: 'Hacked',
        })
      ).rejects.toThrow();
    });

    test('users cannot change their user ID', async () => {
      await expect(
        aliceDb.firestore().collection('users').doc('alice').update({
          id: 'alice2',
        })
      ).rejects.toThrow();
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

      await expect(
        aliceDb.firestore()
          .collection('users').doc('alice')
          .collection('notifications').doc('notif1').get()
      ).resolves.not.toThrow();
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

      await expect(
        bobDb.firestore()
          .collection('users').doc('alice')
          .collection('notifications').doc('notif1').get()
      ).rejects.toThrow();
    });

    test('users cannot create notifications directly', async () => {
      await expect(
        aliceDb.firestore()
          .collection('users').doc('alice')
          .collection('notifications').doc('notif1').set({
            id: 'notif1',
            title: 'Test',
            body: 'Test body',
            read: false,
            createdAt: new Date(),
          })
      ).rejects.toThrow();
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

      await expect(
        aliceDb.firestore()
          .collection('users').doc('alice')
          .collection('notifications').doc('notif1').update({
            read: true,
          })
      ).resolves.not.toThrow();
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

      await expect(
        unauthenticatedDb.firestore().collection('rides').doc('ride1').get()
      ).resolves.not.toThrow();
    });
  });

  describe('Create Access', () => {
    test('authenticated users can create rides with valid data', async () => {
      await expect(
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
      ).resolves.not.toThrow();
    });

    test('users cannot create rides for other drivers', async () => {
      await expect(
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
      ).rejects.toThrow();
    });

    test('users cannot create rides without required fields', async () => {
      await expect(
        aliceDb.firestore().collection('rides').doc('ride1').set({
          id: 'ride1',
          driverId: 'alice',
          // Missing required fields
        })
      ).rejects.toThrow();
    });

    test('users cannot create rides with invalid seat count', async () => {
      await expect(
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
      ).rejects.toThrow();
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
      await expect(
        aliceDb.firestore().collection('rides').doc('ride1').update({
          availableSeats: 3,
        })
      ).resolves.not.toThrow();
    });

    test('users cannot update other drivers\' rides', async () => {
      await expect(
        bobDb.firestore().collection('rides').doc('ride1').update({
          availableSeats: 3,
        })
      ).rejects.toThrow();
    });

    test('driver cannot change driverId', async () => {
      await expect(
        aliceDb.firestore().collection('rides').doc('ride1').update({
          driverId: 'bob',
        })
      ).rejects.toThrow();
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

      await expect(
        aliceDb.firestore()
          .collection('rides').doc('ride1')
          .collection('activity_logs').doc('log1').get()
      ).resolves.not.toThrow();
    });

    test('authenticated users can create activity logs', async () => {
      await expect(
        aliceDb.firestore()
          .collection('rides').doc('ride1')
          .collection('activity_logs').doc('log1').set({
            id: 'log1',
            rideId: 'ride1',
            type: 'booking_requested',
            timestamp: new Date(),
            description: 'Test log',
          })
      ).resolves.not.toThrow();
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

      await expect(
        aliceDb.firestore()
          .collection('rides').doc('ride1')
          .collection('activity_logs').doc('log1').update({
            description: 'Modified',
          })
      ).rejects.toThrow();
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
      await expect(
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
      ).resolves.not.toThrow();
    });

    test('users cannot create bookings for other passengers', async () => {
      await expect(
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
      ).rejects.toThrow();
    });

    test('bookings must have required fields', async () => {
      await expect(
        bobDb.firestore().collection('bookings').doc('booking1').set({
          id: 'booking1',
          rideId: 'ride1',
          passengerId: 'bob',
          // Missing required fields
        })
      ).rejects.toThrow();
    });

    test('bookings must be created with status pending', async () => {
      await expect(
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
      ).rejects.toThrow();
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
      await expect(
        bobDb.firestore().collection('bookings').doc('booking1').get()
      ).resolves.not.toThrow();
    });

    test('driver can read bookings for their ride', async () => {
      await expect(
        aliceDb.firestore().collection('bookings').doc('booking1').get()
      ).resolves.not.toThrow();
    });

    test('other users cannot read bookings', async () => {
      await expect(
        charlieDb.firestore().collection('bookings').doc('booking1').get()
      ).rejects.toThrow();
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
      await expect(
        aliceDb.firestore().collection('bookings').doc('booking1').update({
          status: 'confirmed',
        })
      ).resolves.not.toThrow();
    });

    test('passenger cannot change critical fields', async () => {
      await expect(
        bobDb.firestore().collection('bookings').doc('booking1').update({
          passengerId: 'charlie', // Cannot change passengerId
        })
      ).rejects.toThrow();
    });

    test('cannot change seatsBooked', async () => {
      await expect(
        bobDb.firestore().collection('bookings').doc('booking1').update({
          seatsBooked: 3, // Cannot change seatsBooked
        })
      ).rejects.toThrow();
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
      await expect(
        aliceDb.firestore().collection('live_locations').doc('ride1').set({
          ride_id: 'ride1',
          driver_id: 'alice',
          passenger_ids: ['bob'],
          is_sharing_active: true,
        })
      ).resolves.not.toThrow();
    });

    test('passenger cannot create live location document', async () => {
      await expect(
        bobDb.firestore().collection('live_locations').doc('ride1').set({
          ride_id: 'ride1',
          driver_id: 'alice',
          passenger_ids: ['bob'],
          is_sharing_active: true,
        })
      ).rejects.toThrow();
    });

    test('live location must have required fields', async () => {
      await expect(
        aliceDb.firestore().collection('live_locations').doc('ride1').set({
          ride_id: 'ride1',
          driver_id: 'alice',
          // Missing required fields
        })
      ).rejects.toThrow();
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
      await expect(
        aliceDb.firestore().collection('live_locations').doc('ride1').get()
      ).resolves.not.toThrow();
    });

    test('confirmed passenger can read live location', async () => {
      await expect(
        bobDb.firestore().collection('live_locations').doc('ride1').get()
      ).resolves.not.toThrow();
    });

    test('unconfirmed user cannot read live location', async () => {
      await expect(
        charlieDb.firestore().collection('live_locations').doc('ride1').get()
      ).rejects.toThrow();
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
      await expect(
        aliceDb.firestore().collection('live_locations').doc('ride1').update({
          is_sharing_active: false,
        })
      ).resolves.not.toThrow();
    });

    test('passenger cannot update live location', async () => {
      await expect(
        bobDb.firestore().collection('live_locations').doc('ride1').update({
          is_sharing_active: false,
        })
      ).rejects.toThrow();
    });

    test('driver cannot change driver_id', async () => {
      await expect(
        aliceDb.firestore().collection('live_locations').doc('ride1').update({
          driver_id: 'bob',
        })
      ).rejects.toThrow();
    });
  });
});

describe('Edge Cases', () => {
  test('unauthenticated users cannot create any documents', async () => {
    await expect(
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
    ).rejects.toThrow();
  });
});

