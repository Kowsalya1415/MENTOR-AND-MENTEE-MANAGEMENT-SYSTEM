/**
 * @description Unit tests for AcademicActivitiesService
 * Validates listing by Mentee__c with optional semester__c and presented__c filters,
 * sorting/limit behavior, and security alignment. No SeeAllData, uses @TestSetup and assertions.
 */
@IsTest
private class AcademicActivitiesServiceTest {

    private class TD {
        static Id menteeId;
        static Id actAId;
        static Id actBId;
    }

    @TestSetup
    static void setupData() {
        // Create a Standard User for runAs
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            Alias = 'aactst',
            Email = 'aactst@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Username = 'aactst' + DateTime.now().getTime() + '@example.com'
        );
        insert u;

        System.runAs(u) {
            // Seed a mentee
            Mentee__c mentee = new Mentee__c(Name = 'Mentee Activities');
            insert mentee;
            TD.menteeId = mentee.Id;

            // Two Academic_Activities__c records for the mentee
            Academic_Activities__c a1 = new Academic_Activities__c(
                Name = 'Activities Sem 5 - Presented',
                Mentee__c = TD.menteeId,
                Roll_Number__c = 'RN1001',
                semester__c = '5',
                presented__c = 'Yes',
                extra_curricular_activities__c = 'Sports',
                credit_courses__c = 'AI-900',
                curricular_activities__c = 'NSS',
                Internship__c = 'Summer Intern at ABC',
                online_courses__c = 'Coursera - ML',
                paper_presentation__c = 'Paper on Algorithms',
                project_presentation__c = 'Capstone Project'
            );
            Academic_Activities__c a2 = new Academic_Activities__c(
                Name = 'Activities Sem 6 - Not Presented',
                Mentee__c = TD.menteeId,
                Roll_Number__c = 'RN1001',
                semester__c = '6',
                presented__c = 'No',
                extra_curricular_activities__c = 'Cultural',
                credit_courses__c = 'PL-300',
                curricular_activities__c = 'Rotaract',
                Internship__c = 'Winter Intern at XYZ',
                online_courses__c = 'Udemy - React',
                paper_presentation__c = 'None',
                project_presentation__c = 'Mini Project'
            );
            insert new List<Academic_Activities__c>{ a1, a2 };
            TD.actAId = a1.Id;
            TD.actBId = a2.Id;

            // Unrelated activities to ensure filters work
            Academic_Activities__c other = new Academic_Activities__c(
                Name = 'Other Mentee Activities',
                Roll_Number__c = 'RN9999',
                semester__c = '1',
                presented__c = 'No'
            );
            insert other;
        }
    }

    @IsTest
    static void test_getActivitiesByMentee_basic() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'aactst' LIMIT 1]) {
            Test.startTest();
            List<AcademicActivitiesService.ActivitiesRow> rows =
                AcademicActivitiesService.getActivitiesByMentee(
                    TD.menteeId, null, null, 50,
                    AcademicActivitiesService.SORT_FIELD.NAME, true
                );
            Test.stopTest();

            System.assertNotEquals(null, rows, 'Rows must not be null');
            System.assert(rows.size() >= 2, 'Should return at least two activities for mentee');
            for (AcademicActivitiesService.ActivitiesRow r : rows) {
                System.assertEquals(TD.menteeId, r.menteeId, 'Mentee filter must be applied');
                System.assertNotEquals(null, r.id, 'Id should be present');
                System.assertNotEquals(null, r.name, 'Name should be present');
            }
        }
    }

    @IsTest
    static void test_getActivitiesByMentee_semester_and_presented_filters() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'aactst' LIMIT 1]) {
            Test.startTest();
            List<AcademicActivitiesService.ActivitiesRow> sem5Presented =
                AcademicActivitiesService.getActivitiesByMentee(
                    TD.menteeId, '5', 'Yes', 50,
                    AcademicActivitiesService.SORT_FIELD.SEMESTER__C, true
                );
            Test.stopTest();

            System.assert(sem5Presented.size() >= 1, 'Expected at least one semester 5 presented activity');
            for (AcademicActivitiesService.ActivitiesRow r : sem5Presented) {
                System.assertEquals('5', r.semester, 'Semester should be 5');
                System.assertEquals('Yes', r.presented, 'Presented should be Yes');
            }
        }
    }

    @IsTest
    static void test_getActivitiesByMentee_limit_and_sort() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'aactst' LIMIT 1]) {
            Test.startTest();
            List<AcademicActivitiesService.ActivitiesRow> limited =
                AcademicActivitiesService.getActivitiesByMentee(
                    TD.menteeId, null, null, 1,
                    AcademicActivitiesService.SORT_FIELD.ROLL_NUMBER__C, true
                );
            Test.stopTest();

            System.assertEquals(1, limited.size(), 'Limit should restrict to 1 record');
            System.assertNotEquals(null, limited[0].id, 'Row should have Id');
        }
    }

    @IsTest
    static void test_getActivitiesByMentee_nullMentee_returnsEmpty() {
        Test.startTest();
        List<AcademicActivitiesService.ActivitiesRow> rows =
            AcademicActivitiesService.getActivitiesByMentee(
                null, null, null, 10,
                AcademicActivitiesService.SORT_FIELD.NAME, true
            );
        Test.stopTest();

        System.assertEquals(0, rows.size(), 'Null mentee should return empty list');
    }
}
