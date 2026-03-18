/**
 * @description Unit tests for AcademicPerformanceService
 * Covers list by mentee with filters, sorting/limit, and get by Id. No SeeAllData, uses @TestSetup and assertions.
 */
@IsTest
private class AcademicPerformanceServiceTest {

    private class TD {
        static Id menteeId;
        static Id perfAId;
        static Id perfBId;
    }

    @TestSetup
    static void setupData() {
        // Create a Standard User for runAs context
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            Alias = 'aptest',
            Email = 'aptest@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Username = 'aptest' + DateTime.now().getTime() + '@example.com'
        );
        insert u;

        System.runAs(u) {
            // Seed a Mentee
            Mentee__c mentee = new Mentee__c(Name = 'Mentee AP');
            insert mentee;
            TD.menteeId = mentee.Id;

            // Seed two Academic_Performance__c records
            Academic_Performance__c ap1 = new Academic_Performance__c(
                Name = 'AP - DSA',
                Mentee__c = TD.menteeId,
                Course_Code__c = 'CS201',
                Course_Name__c = 'Data Structures',
                CAT_1__c = 20,
                CAT_2__c = 18,
                CAT_3__c = 19,
                Internal__c = 58,
                ESE__c = 'A',
                Semester__c = '5'
            );
            Academic_Performance__c ap2 = new Academic_Performance__c(
                Name = 'AP - DBMS',
                Mentee__c = TD.menteeId,
                Course_Code__c = 'CS202',
                Course_Name__c = 'Databases',
                CAT_1__c = 22,
                CAT_2__c = 21,
                CAT_3__c = 20,
                Internal__c = 63,
                ESE__c = 'B',
                Semester__c = '5'
            );
            insert new List<Academic_Performance__c>{ ap1, ap2 };
            TD.perfAId = ap1.Id;
            TD.perfBId = ap2.Id;

            // Unrelated record to ensure mentee filter works
            Academic_Performance__c other = new Academic_Performance__c(
                Name = 'Other Mentee AP',
                Course_Code__c = 'CS999',
                Course_Name__c = 'Other'
            );
            insert other;
        }
    }

    @IsTest
    static void test_getPerformancesByMentee_basic() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'aptest' LIMIT 1]) {
            Test.startTest();
            List<AcademicPerformanceService.PerformanceRow> rows =
                AcademicPerformanceService.getPerformancesByMentee(
                    TD.menteeId, null, null, null, 50,
                    AcademicPerformanceService.SORT_FIELD.NAME, true
                );
            Test.stopTest();

            System.assertNotEquals(null, rows, 'Rows should not be null');
            System.assert(rows.size() >= 2, 'Should return at least two records for mentee');
            for (AcademicPerformanceService.PerformanceRow r : rows) {
                System.assertEquals(TD.menteeId, r.menteeId, 'Mentee filter must apply');
                System.assertNotEquals(null, r.id, 'Id must be present');
                System.assertNotEquals(null, r.name, 'Name must be present');
            }
        }
    }

    @IsTest
    static void test_getPerformancesByMentee_semester_and_course_filters() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'aptest' LIMIT 1]) {
            Test.startTest();
            List<AcademicPerformanceService.PerformanceRow> rows =
                AcademicPerformanceService.getPerformancesByMentee(
                    TD.menteeId, '5', 'CS201', null, 50,
                    AcademicPerformanceService.SORT_FIELD.COURSE_CODE__C, true
                );
            Test.stopTest();

            System.assert(rows.size() >= 1, 'Expected record(s) in semester 5 with course code CS201');
            for (AcademicPerformanceService.PerformanceRow r : rows) {
                System.assertEquals('5', r.semester, 'Semester should be 5');
                System.assertEquals('CS201', r.courseCode, 'Course code should match filter');
            }
        }
    }

    @IsTest
    static void test_getPerformancesByMentee_courseName_search_and_limit() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'aptest' LIMIT 1]) {
            Test.startTest();
            List<AcademicPerformanceService.PerformanceRow> rows =
                AcademicPerformanceService.getPerformancesByMentee(
                    TD.menteeId, null, null, 'data', 1,
                    AcademicPerformanceService.SORT_FIELD.COURSE_NAME__C, true
                );
            Test.stopTest();

            System.assertEquals(1, rows.size(), 'Limit 1 should restrict the results');
            System.assert(rows[0].courseName != null && rows[0].courseName.toLowerCase().contains('data'),
                'Course name should contain "data"');
        }
    }

    @IsTest
    static void test_getPerformancesByMentee_nullMentee_returnsEmpty() {
        Test.startTest();
        List<AcademicPerformanceService.PerformanceRow> rows =
            AcademicPerformanceService.getPerformancesByMentee(
                null, null, null, null, 10,
                AcademicPerformanceService.SORT_FIELD.NAME, true
            );
        Test.stopTest();
        System.assertEquals(0, rows.size(), 'Null mentee should return empty list');
    }

    @IsTest
    static void test_getPerformanceById() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'aptest' LIMIT 1]) {
            Test.startTest();
            AcademicPerformanceService.PerformanceRow r =
                AcademicPerformanceService.getPerformanceById(TD.perfBId);
            Test.stopTest();

            System.assertNotEquals(null, r, 'Should return a row');
            System.assertEquals(TD.perfBId, r.id, 'Id should match');
            System.assertEquals('AP - DBMS', r.name, 'Name should match seeded value');
            System.assertEquals('CS202', r.courseCode, 'Course code should match');
        }
    }

    @IsTest
    static void test_getPerformanceById_null_returnsNull() {
        Test.startTest();
        AcademicPerformanceService.PerformanceRow r =
            AcademicPerformanceService.getPerformanceById(null);
        Test.stopTest();
        System.assertEquals(null, r, 'Null Id should return null');
    }
}
