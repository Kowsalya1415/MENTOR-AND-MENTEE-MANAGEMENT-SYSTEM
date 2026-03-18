/**
 * @description Unit tests for MonthlyMentoringReportService
 * Validates list and single-record fetch with filters, sorting, and limits.
 */
@IsTest
private class MonthlyMentoringReportServiceTest {

    private class TD {
        static Id mentorUserId;
        static Id mentorId;
        static Id menteeId;
        static Id reportAId;
        static Id reportBId;
    }

    @TestSetup
    static void setupData() {
        // Create a Standard User for runAs
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            Alias = 'mmrtest',
            Email = 'mmrtest@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            Username = 'mmrtest' + DateTime.now().getTime() + '@example.com'
        );
        insert u;
        TD.mentorUserId = u.Id;

        System.runAs(u) {
            // Create mentor and mentee records
            Mentor__c mentor = new Mentor__c(Name = 'Mentor Z');
            insert mentor;
            TD.mentorId = mentor.Id;

            Mentee__c mentee = new Mentee__c(Name = 'Mentee Z');
            insert mentee;
            TD.menteeId = mentee.Id;

            // Create two monthly reports with different dates/months/years
            Monthly_Mentoring_Report__c r1 = new Monthly_Mentoring_Report__c(
                Name = 'Report A',
                Mentor__c = TD.mentorId,
                Mentor_User__c = TD.mentorUserId,
                Mentee__c = TD.menteeId,
                Discussion_Date__c = Date.today().addDays(-7),
                Discussion_Time__c = Time.newInstance(10, 30, 0, 0),
                Mode_of_Discussion__c = 'In Person',
                Difficulty_Type__c = 'Academic',
                Placement_Preparation_Status__c = 'In Progress',
                Month__c = 'March',
                Year__c = Date.today().year()
            );
            Monthly_Mentoring_Report__c r2 = new Monthly_Mentoring_Report__c(
                Name = 'Report B',
                Mentor__c = TD.mentorId,
                Mentor_User__c = TD.mentorUserId,
                Mentee__c = TD.menteeId,
                Discussion_Date__c = Date.today(),
                Discussion_Time__c = Time.newInstance(15, 0, 0, 0),
                Mode_of_Discussion__c = 'Online',
                Difficulty_Type__c = 'Personal',
                Placement_Preparation_Status__c = 'Not Started',
                Month__c = 'April',
                Year__c = Date.today().year()
            );
            insert new List<Monthly_Mentoring_Report__c>{ r1, r2 };
            TD.reportAId = r1.Id;
            TD.reportBId = r2.Id;

            // Unrelated report to ensure filters work
            Monthly_Mentoring_Report__c other = new Monthly_Mentoring_Report__c(
                Name = 'Other Report',
                Month__c = 'January',
                Year__c = Date.today().year()
            );
            insert other;
        }
    }

    @IsTest
    static void test_getMonthlyReports_byMentorUser() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'mmrtest' LIMIT 1]) {
            Test.startTest();
            List<MonthlyMentoringReportService.ReportRow> rows =
                MonthlyMentoringReportService.getMonthlyReports(
                    TD.mentorUserId,
                    null,
                    null,
                    null,
                    null,
                    50,
                    MonthlyMentoringReportService.SORT_FIELD.DISCUSSION_DATE__C,
                    null // default DESC for date
                );
            Test.stopTest();

            System.assertNotEquals(null, rows, 'Result should not be null');
            System.assert(rows.size() >= 2, 'Should return at least the two seeded reports');
            // Validate key fields populated
            for (MonthlyMentoringReportService.ReportRow r : rows) {
                System.assertNotEquals(null, r.id, 'Id must be populated');
                System.assertNotEquals(null, r.name, 'Name must be populated');
                System.assertEquals(TD.mentorUserId, r.mentorUserId, 'Mentor_User__c should match filter');
            }
        }
    }

    @IsTest
    static void test_getMonthlyReports_filters_month_year() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'mmrtest' LIMIT 1]) {
            Test.startTest();
            List<MonthlyMentoringReportService.ReportRow> marchRows =
                MonthlyMentoringReportService.getMonthlyReports(
                    TD.mentorUserId,
                    TD.mentorId,
                    TD.menteeId,
                    'March',
                    Date.today().year(),
                    50,
                    MonthlyMentoringReportService.SORT_FIELD.NAME,
                    true
                );
            Test.stopTest();

            System.assert(marchRows.size() >= 1, 'Expected at least one March report');
            Boolean hasReportA = false;
            for (MonthlyMentoringReportService.ReportRow r : marchRows) {
                System.assertEquals('March', r.month, 'Month should be March');
                System.assertEquals(Date.today().year(), r.year, 'Year should match');
                if (r.name == 'Report A') {
                    hasReportA = true;
                }
            }
            System.assertEquals(true, hasReportA, 'Should include Report A');
        }
    }

    @IsTest
    static void test_getMonthlyReports_limit_and_sort() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'mmrtest' LIMIT 1]) {
            Test.startTest();
            List<MonthlyMentoringReportService.ReportRow> limitedRows =
                MonthlyMentoringReportService.getMonthlyReports(
                    TD.mentorUserId,
                    null,
                    null,
                    null,
                    null,
                    1,
                    MonthlyMentoringReportService.SORT_FIELD.DISCUSSION_DATE__C,
                    false
                );
            Test.stopTest();

            System.assertEquals(1, limitedRows.size(), 'Limit should restrict to 1 row');
            System.assertNotEquals(null, limitedRows[0].id, 'Row should have Id');
        }
    }

    @IsTest
    static void test_getMonthlyReportById() {
        System.runAs([SELECT Id FROM User WHERE Alias = 'mmrtest' LIMIT 1]) {
            Test.startTest();
            MonthlyMentoringReportService.ReportRow r =
                MonthlyMentoringReportService.getMonthlyReportById(TD.reportBId);
            Test.stopTest();

            System.assertNotEquals(null, r, 'Should return a row');
            System.assertEquals(TD.reportBId, r.id, 'Id should match');
            System.assertEquals('Report B', r.name, 'Name should match');
            System.assertEquals('Online', r.modeOfDiscussion, 'Mode should match');
        }
    }

    @IsTest
    static void test_getMonthlyReportById_null() {
        Test.startTest();
        MonthlyMentoringReportService.ReportRow r =
            MonthlyMentoringReportService.getMonthlyReportById(null);
        Test.stopTest();

        System.assertEquals(null, r, 'Null Id should return null');
    }
}
