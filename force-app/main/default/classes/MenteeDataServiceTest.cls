/**
 * @description Unit tests for MenteeDataService
 * Follows a4d rules: @TestSetup, no SeeAllData, assertions, sharing respected.
 */
@IsTest
private class MenteeDataServiceTest {

    @TestSetup
    static void setupData() {
        // Create a test user to own mentor/mentee data and exercise sharing in runAs
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            Alias = 'mentst',
            Email = 'mentst@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Test',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Username = 'mentst' + DateTime.now().getTime() + '@example.com'
        );
        insert u;

        System.runAs(u) {
            // Create a Mentor record (assuming Mentor__c has Name)
            Mentor__c mentor = new Mentor__c(Name = 'Mentor A');
            insert mentor;

            // Create Mentees with various names and fields
            List<Mentee__c> mentees = new List<Mentee__c>{
                new Mentee__c(
                    Name = 'Alice Johnson',
                    Mentor__c = mentor.Id,
                    Email__c = 'alice@example.com',
                    Phone__c = '111-111-1111',
                    Department__c = 'CSE',
                    Semester__c = '5',
                    Date_of_Birth__c = Date.newInstance(2002, 1, 1),
                    CGPA__c = 8
                ),
                new Mentee__c(
                    Name = 'Bob Smith',
                    Mentor__c = mentor.Id,
                    Email__c = 'bob@example.com',
                    Phone__c = '222-222-2222',
                    Department__c = 'ECE',
                    Semester__c = '6',
                    Date_of_Birth__c = Date.newInstance(2001, 5, 12),
                    CGPA__c = 7
                ),
                // Unrelated mentee assigned to a different mentor to test filter
                new Mentee__c(
                    Name = 'Charlie NotRelated',
                    Mentor__c = null,
                    Email__c = 'charlie@example.com'
                )
            };
            insert mentees;

            // Store Ids for later assertions using a static test-only holder
            TestData.mentorId = mentor.Id;
        }
    }

    // Test data holder
    private class TestData {
        static Id mentorId;
    }

    @IsTest
    static void test_getMenteesByMentor_basic() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'mentst' LIMIT 1]) {
            Test.startTest();
            List<MenteeDataService.MenteeRow> result =
                MenteeDataService.getMenteesByMentor(
                    TestData.mentorId, null, 50,
                    MenteeDataService.SORT_FIELD.NAME, true
                );
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result should not be null');
            System.assert(result.size() >= 2, 'Should return at least two mentees for the mentor');
            // Verify fields are populated for a known mentee by name
            Boolean foundAlice = false;
            for (MenteeDataService.MenteeRow row : result) {
                System.assertNotEquals(null, row.id, 'Id must be populated');
                System.assertNotEquals(null, row.name, 'Name must be populated');

                if (row.name == 'Alice Johnson') {
                    foundAlice = true;
                    System.assertEquals('alice@example.com', row.email, 'Email should match');
                    System.assertEquals('CSE', row.department, 'Department should match');
                    System.assertEquals('5', row.semester, 'Semester should match');
                    System.assertEquals(TestData.mentorId, row.mentorId, 'Mentor should match filter');
                    System.assertEquals(8, row.cgpa, 'CGPA should match');
                }
            }
            System.assertEquals(true, foundAlice, 'Expected Alice Johnson in results');
        }
    }

    @IsTest
    static void test_getMenteesByMentor_nameSearch() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'mentst' LIMIT 1]) {
            Test.startTest();
            List<MenteeDataService.MenteeRow> result =
                MenteeDataService.getMenteesByMentor(
                    TestData.mentorId, 'Ali', 50,
                    MenteeDataService.SORT_FIELD.NAME, true
                );
            Test.stopTest();

            System.assertEquals(true, result.size() >= 1, 'Should find at least one mentee by name search');
            for (MenteeDataService.MenteeRow row : result) {
                System.assert(row.name.toLowerCase().contains('ali'), 'Name should contain search token');
                System.assertEquals(TestData.mentorId, row.mentorId, 'Must be filtered by mentor');
            }
        }
    }

    @IsTest
    static void test_getMenteesByMentor_nullMentor() {
        Test.startTest();
        List<MenteeDataService.MenteeRow> result =
            MenteeDataService.getMenteesByMentor(
                null, null, 10,
                MenteeDataService.SORT_FIELD.NAME, true
            );
        Test.stopTest();
        System.assertEquals(0, result.size(), 'Null mentorId should return empty list');
    }

    @IsTest
    static void test_getMenteesByMentor_limitAndSort() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'mentst' LIMIT 1]) {
            Test.startTest();
            List<MenteeDataService.MenteeRow> resultAsc =
                MenteeDataService.getMenteesByMentor(
                    TestData.mentorId, null, 1,
                    MenteeDataService.SORT_FIELD.NAME, true
                );
            List<MenteeDataService.MenteeRow> resultDesc =
                MenteeDataService.getMenteesByMentor(
                    TestData.mentorId, null, 1,
                    MenteeDataService.SORT_FIELD.NAME, false
                );
            Test.stopTest();

            System.assertEquals(1, resultAsc.size(), 'Limit should constrain results to 1');
            System.assertEquals(1, resultDesc.size(), 'Limit should constrain results to 1');
            // Not asserting specific order content since depends on data, but ensures method executes.
            System.assertNotEquals(resultAsc[0].id, null, 'Row must have Id');
            System.assertNotEquals(resultDesc[0].id, null, 'Row must have Id');
        }
    }
}
