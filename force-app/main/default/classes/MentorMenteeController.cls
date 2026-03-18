public with sharing class MentorMenteeController {

    /*
    =====================================================
    1️⃣ GET MENTEES FOR LOGGED-IN MENTOR
    =====================================================
    */
    @AuraEnabled(cacheable=true)
    public static List<Mentee__c> getMentees() {

        Id userId = UserInfo.getUserId();

        // Get Mentor record linked to logged-in User
        Mentor__c mentorRec = [
            SELECT Id 
            FROM Mentor__c 
            WHERE Mentor_user__c = :userId 
            LIMIT 1
        ];

        // Return assigned mentees
        return [
            SELECT Id, Name, Email__c, Phone__c, Department__c, Semester__c, CGPA__c
            FROM Mentee__c
            WHERE Mentor__c = :mentorRec.Id
            ORDER BY Name
        ];
    }


    /*
    =====================================================
    2️⃣ GET FULL DETAILS OF SELECTED MENTEE
    =====================================================
    */
    @AuraEnabled(cacheable=true)
    public static Mentee__c getMenteeDetails(Id menteeId) {

        return [
            SELECT Id, Name, Email__c, Phone__c, Blood_Group__c,
                   Department__c, CGPA__c, Date_of_Birth__c,
                   Roll_Number__c, Semester__c,

                /* Academic Performance */
                (SELECT Id, Course_Code__c, Course_Name__c,
                        CAT_1__c, CAT_2__c, CAT_3__c,
                        Internal__c, ESE__c, Semester__c
                 FROM Academic_Performances__r),

                /* Semester Activities */
                (SELECT Id, credit_courses__c,
                        curricular_activities__c,
                        extra_curricular_activities__c,
                        Internship__c,
                        online_courses__c,
                        paper_presentation__c,
                        project_presentation__c,
                        semester__c
                 FROM semester_activities__r),

                /* Monthly Reports */
                (SELECT Id, Name, Month__c, Year__c,
                        Difficulty_Type__c,
                        Placement_Preparation_Status__c,
                        Mode_of_Discussion__c
                 FROM Monthly_Mentoring_Reports__r)

            FROM Mentee__c
            WHERE Id = :menteeId
        ];
    }


    /*
    =====================================================
    3️⃣ GET LOGGED-IN STUDENT DATA
    =====================================================
    */
    @AuraEnabled(cacheable=true)
    public static Mentee__c getStudentData() {

        Id userId = UserInfo.getUserId();

        return [
            SELECT Id, Name, Email__c, Phone__c,
                   Department__c, CGPA__c,
                   Blood_Group__c, Semester__c,

                /* Academic Performance */
                (SELECT Id, Course_Code__c, Course_Name__c,
                        CAT_1__c, CAT_2__c, CAT_3__c,
                        Internal__c, ESE__c
                 FROM Academic_Performances__r),

                /* Semester Activities */
                (SELECT Id, credit_courses__c,
                        curricular_activities__c,
                        Internship__c,
                        online_courses__c,
                        semester__c
                 FROM semester_activities__r),

                /* Monthly Reports */
                (SELECT Id, Name, Month__c, Year__c,
                        Difficulty_Type__c,
                        Placement_Preparation_Status__c
                 FROM Monthly_Mentoring_Reports__r)

            FROM Mentee__c
            WHERE OwnerId = :userId
            LIMIT 1
        ];
    }


    /*
    =====================================================
    4️⃣ SEND MONTHLY REPORT TO HOD (EMAIL)
    =====================================================
    */
    @AuraEnabled
    public static void sendReportToHOD(Id reportId) {

        Monthly_Mentoring_Report__c report = [
            SELECT Id, Name, Month__c, Year__c,
                   Mentee__r.Name,
                   Mentor__r.Name
            FROM Monthly_Mentoring_Report__c
            WHERE Id = :reportId
        ];

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();

        mail.setToAddresses(new String[] {'hod@college.com'});

        mail.setSubject('Monthly Mentoring Report - ' + report.Mentee__r.Name);

        mail.setPlainTextBody(
            'Monthly Mentoring Report Details:\n\n' +
            'Mentee Name: ' + report.Mentee__r.Name + '\n' +
            'Mentor Name: ' + report.Mentor__r.Name + '\n' +
            'Month: ' + report.Month__c + '\n' +
            'Year: ' + report.Year__c + '\n\n' +
            'Report Name: ' + report.Name
        );

        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
    }
}