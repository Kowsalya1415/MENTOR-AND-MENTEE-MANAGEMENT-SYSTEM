/**
 * @description LWC data service for Academic Activities (assumed API: Academic_Activities__c).
 * Provides cacheable list by Mentee__c with optional semester__c and presented__c filters.
 * Enforces sharing and FLS via WITH SECURITY_ENFORCED and returns a DTO with a stable contract.
 */
public with sharing class AcademicActivitiesService {

    public enum SORT_FIELD {
        NAME,
        SEMESTER__C,
        ROLL_NUMBER__C
    }

    public class ActivitiesRow {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id menteeId;
        @AuraEnabled public String rollNumber;
        @AuraEnabled public String semester; // semester__c picklist text
        @AuraEnabled public String extraCurricularActivities; // extra_curricular_activities__c picklist text
        @AuraEnabled public String presented; // presented__c picklist text
        @AuraEnabled public String creditCourses;
        @AuraEnabled public String curricularActivities;
        @AuraEnabled public String internship;
        @AuraEnabled public String onlineCourses;
        @AuraEnabled public String paperPresentation;
        @AuraEnabled public String projectPresentation;

        public ActivitiesRow() {}
        public ActivitiesRow(Academic_Activities__c a) {
            this.id = a.Id;
            this.name = a.Name;
            this.menteeId = (Id)a.get('Mentee__c');
            this.rollNumber = (String)a.get('Roll_Number__c');
            this.semester = (String)a.get('semester__c');
            this.extraCurricularActivities = (String)a.get('extra_curricular_activities__c');
            this.presented = (String)a.get('presented__c');
            this.creditCourses = (String)a.get('credit_courses__c');
            this.curricularActivities = (String)a.get('curricular_activities__c');
            this.internship = (String)a.get('Internship__c');
            this.onlineCourses = (String)a.get('online_courses__c');
            this.paperPresentation = (String)a.get('paper_presentation__c');
            this.projectPresentation = (String)a.get('project_presentation__c');
        }
    }

    /**
     * Lists Academic_Activities__c by Mentee__c with optional filters.
     * @param menteeId Required filter by Mentee__c
     * @param semester Optional filter by semester__c picklist value
     * @param presented Optional filter by presented__c picklist value
     * @param limitSize Optional max results (default 50, max 200)
     * @param sortField Optional sort field enum (default NAME)
     * @param ascending Optional direction (default true)
     */
    @AuraEnabled(cacheable=true)
    public static List<ActivitiesRow> getActivitiesByMentee(
        Id menteeId,
        String semester,
        String presented,
        Integer limitSize,
        SORT_FIELD sortField,
        Boolean ascending
    ) {
        if (menteeId == null) {
            return new List<ActivitiesRow>();
        }
        Integer safeLimit = (limitSize == null) ? 50 : Math.max(1, Math.min(limitSize, 200));
        SORT_FIELD safeSort = (sortField == null) ? SORT_FIELD.NAME : sortField;
        Boolean isAsc = (ascending == null) ? true : ascending;

        String orderByClause = buildOrderByClause(safeSort, isAsc);

        List<String> where = new List<String>();
        where.add('Mentee__c = :menteeId');
        if (String.isNotBlank(semester)) {
            where.add('semester__c = :semester');
        }
        if (String.isNotBlank(presented)) {
            where.add('presented__c = :presented');
        }
        String whereClause = ' WHERE ' + String.join(where, ' AND ');

        String soql =
            'SELECT Id, Name, Mentee__c, Roll_Number__c, semester__c, extra_curricular_activities__c, presented__c, ' +
            'credit_courses__c, curricular_activities__c, Internship__c, online_courses__c, paper_presentation__c, project_presentation__c ' +
            'FROM Academic_Activities__c' +
            whereClause + ' ' + orderByClause + ' ' +
            'LIMIT :safeLimit';

        List<Academic_Activities__c> rows = Database.query(soql + ' WITH SECURITY_ENFORCED');

        List<ActivitiesRow> result = new List<ActivitiesRow>(rows.size());
        for (Academic_Activities__c a : rows) {
            result.add(new ActivitiesRow(a));
        }
        return result;
    }

    private static String buildOrderByClause(SORT_FIELD field, Boolean asc) {
        String direction = asc ? 'ASC' : 'DESC';
        switch on field {
            when NAME {
                return 'ORDER BY Name ' + direction + ' NULLS LAST';
            }
            when SEMESTER__C {
                return 'ORDER BY semester__c ' + direction + ' NULLS LAST';
            }
            when ROLL_NUMBER__C {
                return 'ORDER BY Roll_Number__c ' + direction + ' NULLS LAST';
            }
        }
        return 'ORDER BY Name ' + direction + ' NULLS LAST';
    }
}
