/**
 * @description Service class providing LWC-safe, cacheable read access to Monthly_Mentoring_Report__c records.
 * Enforces sharing and field-level security using WITH SECURITY_ENFORCED.
 *
 * Design:
 * - with sharing to respect org-wide defaults and sharing rules
 * - @AuraEnabled(cacheable=true) for read methods suitable for @wire or imperative cached calls
 * - Enum for supported sort fields to avoid string constants
 * - SOQL is selective and FLS-aware; no DML/SOQL in loops
 *
 * Fields covered (subset):
 *  Id, Name, Mentor__c, Mentor_User__c, Mentee__c, Discussion_Date__c, Discussion_Time__c,
 *  Mode_of_Discussion__c, Difficulty_Type__c, Placement_Preparation_Status__c, Month__c, Year__c
 */
public with sharing class MonthlyMentoringReportService {

    /**
     * Supported sort fields as enum (avoid string constants).
     */
    public enum SORT_FIELD {
        NAME,
        DISCUSSION_DATE__C,
        MONTH__C,
        YEAR__C
    }

    /**
     * DTO returned to LWC to stabilize the contract.
     */
    public class ReportRow {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id mentorId;
        @AuraEnabled public Id mentorUserId;
        @AuraEnabled public Id menteeId;
        @AuraEnabled public Date discussionDate;
        @AuraEnabled public Time discussionTime;
        @AuraEnabled public String modeOfDiscussion;
        @AuraEnabled public String difficultyType;
        @AuraEnabled public String placementPreparationStatus;
        @AuraEnabled public String month;
        @AuraEnabled public Integer year;

        public ReportRow() {}
        public ReportRow(Monthly_Mentoring_Report__c r) {
            this.id = r.Id;
            this.name = r.Name;
            this.mentorId = (Id)r.get('Mentor__c');
            this.mentorUserId = (Id)r.get('Mentor_User__c');
            this.menteeId = (Id)r.get('Mentee__c');
            this.discussionDate = (Date)r.get('Discussion_Date__c');
            this.discussionTime = (Time)r.get('Discussion_Time__c');
            this.modeOfDiscussion = (String)r.get('Mode_of_Discussion__c');
            this.difficultyType = (String)r.get('Difficulty_Type__c');
            this.placementPreparationStatus = (String)r.get('Placement_Preparation_Status__c');
            this.month = (String)r.get('Month__c');
            this.year = (Integer)r.get('Year__c');
        }
    }

    /**
     * Returns monthly mentoring reports filtered by optional mentor user, mentor, mentee, month, and year.
     * All parameters are optional, but at least one of mentorUserId/mentorId/menteeId is recommended to keep the query selective.
     *
     * @param mentorUserId Optional filter by Mentor_User__c (User Id)
     * @param mentorId Optional filter by Mentor__c
     * @param menteeId Optional filter by Mentee__c
     * @param month Optional filter by Month__c (picklist text)
     * @param year Optional filter by Year__c (number)
     * @param limitSize Optional max results to return (default 50, max 200)
     * @param sortField Optional enum sort field (default DISCUSSION_DATE__C)
     * @param ascending Optional sort direction (default DESC for date, otherwise ASC)
     * @return List of ReportRow with selected fields only.
     */
    @AuraEnabled(cacheable=true)
    public static List<ReportRow> getMonthlyReports(
        Id mentorUserId,
        Id mentorId,
        Id menteeId,
        String month,
        Integer year,
        Integer limitSize,
        SORT_FIELD sortField,
        Boolean ascending
    ) {
        Integer safeLimit = (limitSize == null) ? 50 : Math.max(1, Math.min(limitSize, 200));
        SORT_FIELD safeSort = (sortField == null) ? SORT_FIELD.DISCUSSION_DATE__C : sortField;

        // Default sort: for date field we commonly want newest first if ascending not provided
        Boolean isAsc = (ascending == null)
            ? (safeSort == SORT_FIELD.DISCUSSION_DATE__C ? false : true)
            : ascending;

        String orderByClause = buildOrderByClause(safeSort, isAsc);

        List<String> where = new List<String>();
        if (mentorUserId != null) {
            where.add('Mentor_User__c = :mentorUserId');
        }
        if (mentorId != null) {
            where.add('Mentor__c = :mentorId');
        }
        if (menteeId != null) {
            where.add('Mentee__c = :menteeId');
        }
        if (String.isNotBlank(month)) {
            where.add('Month__c = :month');
        }
        if (year != null) {
            where.add('Year__c = :year');
        }
        String whereClause = where.isEmpty() ? '' : (' WHERE ' + String.join(where, ' AND '));

        String soql =
            'SELECT Id, Name, Mentor__c, Mentor_User__c, Mentee__c, ' +
            'Discussion_Date__c, Discussion_Time__c, Mode_of_Discussion__c, Difficulty_Type__c, ' +
            'Placement_Preparation_Status__c, Month__c, Year__c ' +
            'FROM Monthly_Mentoring_Report__c' +
            whereClause + ' ' +
            orderByClause + ' ' +
            'LIMIT :safeLimit';

        List<Monthly_Mentoring_Report__c> rows = Database.query(soql + ' WITH SECURITY_ENFORCED');

        List<ReportRow> result = new List<ReportRow>(rows.size());
        for (Monthly_Mentoring_Report__c r : rows) {
            result.add(new ReportRow(r));
        }
        return result;
    }

    /**
     * Returns a single Monthly_Mentoring_Report__c by Id.
     * @param reportId Required Id of Monthly_Mentoring_Report__c
     */
    @AuraEnabled(cacheable=true)
    public static ReportRow getMonthlyReportById(Id reportId) {
        if (reportId == null) {
            return null;
        }
        Monthly_Mentoring_Report__c r = [
            SELECT Id, Name, Mentor__c, Mentor_User__c, Mentee__c,
                   Discussion_Date__c, Discussion_Time__c, Mode_of_Discussion__c, Difficulty_Type__c,
                   Placement_Preparation_Status__c, Month__c, Year__c
            FROM Monthly_Mentoring_Report__c
            WHERE Id = :reportId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
        return new ReportRow(r);
    }

    /**
     * Builds a safe ORDER BY clause from enum + direction.
     */
    private static String buildOrderByClause(SORT_FIELD field, Boolean asc) {
        String direction = asc ? 'ASC' : 'DESC';
        switch on field {
            when NAME {
                return 'ORDER BY Name ' + direction + ' NULLS LAST';
            }
            when DISCUSSION_DATE__C {
                return 'ORDER BY Discussion_Date__c ' + direction + ' NULLS LAST';
            }
            when MONTH__C {
                return 'ORDER BY Month__c ' + direction + ' NULLS LAST';
            }
            when YEAR__C {
                return 'ORDER BY Year__c ' + direction + ' NULLS LAST';
            }
        }
        return 'ORDER BY Discussion_Date__c ' + direction + ' NULLS LAST';
    }
}
