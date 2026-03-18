/**
 * @description LWC data service for Academic Performance records (assumed API: Academic_Performance__c).
 * Provides cacheable list by Mentee__c (with optional Semester__c and Course filters) and single-record fetch by Id.
 * Enforces sharing and FLS via WITH SECURITY_ENFORCED, avoids string constants via enums, and returns a DTO.
 */
public with sharing class AcademicPerformanceService {

    public enum SORT_FIELD {
        NAME,
        COURSE_CODE__C,
        COURSE_NAME__C,
        SEMESTER__C
    }

    public class PerformanceRow {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id menteeId;
        @AuraEnabled public String courseCode;
        @AuraEnabled public String courseName;
        @AuraEnabled public Integer cat1;
        @AuraEnabled public Integer cat2;
        @AuraEnabled public Integer cat3;
        @AuraEnabled public Integer internalMarks;
        @AuraEnabled public String ese;
        @AuraEnabled public String semester;
        @AuraEnabled public Id semesterActivitiesId;

        public PerformanceRow() {}
        public PerformanceRow(Academic_Performance__c ap) {
            this.id = ap.Id;
            this.name = ap.Name;
            this.menteeId = (Id)ap.get('Mentee__c');
            this.courseCode = (String)ap.get('Course_Code__c');
            this.courseName = (String)ap.get('Course_Name__c');
            this.cat1 = (Integer)ap.get('CAT_1__c');
            this.cat2 = (Integer)ap.get('CAT_2__c');
            this.cat3 = (Integer)ap.get('CAT_3__c');
            this.internalMarks = (Integer)ap.get('Internal__c');
            this.ese = (String)ap.get('ESE__c');
            this.semester = (String)ap.get('Semester__c');
            this.semesterActivitiesId = (Id)ap.get('semester_activities__c');
        }
    }

    /**
     * Lists Academic_Performance__c by Mentee__c with optional additional filters.
     * @param menteeId Required filter by Mentee__c
     * @param semester Optional filter by Semester__c (picklist text)
     * @param courseCode Optional filter by Course_Code__c exact match
     * @param courseNameSearch Optional contains filter for Course_Name__c
     * @param limitSize Optional max results (default 50, max 200)
     * @param sortField Optional sort field enum (default NAME)
     * @param ascending Optional direction (default true)
     */
    @AuraEnabled(cacheable=true)
    public static List<PerformanceRow> getPerformancesByMentee(
        Id menteeId,
        String semester,
        String courseCode,
        String courseNameSearch,
        Integer limitSize,
        SORT_FIELD sortField,
        Boolean ascending
    ) {
        if (menteeId == null) {
            return new List<PerformanceRow>();
        }
        Integer safeLimit = (limitSize == null) ? 50 : Math.max(1, Math.min(limitSize, 200));
        SORT_FIELD safeSort = (sortField == null) ? SORT_FIELD.NAME : sortField;
        Boolean isAsc = (ascending == null) ? true : ascending;

        String orderByClause = buildOrderByClause(safeSort, isAsc);

        List<String> where = new List<String>();
        where.add('Mentee__c = :menteeId');
        if (String.isNotBlank(semester)) {
            where.add('Semester__c = :semester');
        }
        if (String.isNotBlank(courseCode)) {
            where.add('Course_Code__c = :courseCode');
        }
        if (String.isNotBlank(courseNameSearch)) {
            where.add('Course_Name__c LIKE :(\'%\' + courseNameSearch + \'%\')');
        }
        String whereClause = ' WHERE ' + String.join(where, ' AND ');

        String soql =
            'SELECT Id, Name, Mentee__c, Course_Code__c, Course_Name__c, ' +
            'CAT_1__c, CAT_2__c, CAT_3__c, Internal__c, ESE__c, Semester__c, semester_activities__c ' +
            'FROM Academic_Performance__c' +
            whereClause + ' ' + orderByClause + ' ' +
            'LIMIT :safeLimit';

        List<Academic_Performance__c> rows = Database.query(soql + ' WITH SECURITY_ENFORCED');

        List<PerformanceRow> result = new List<PerformanceRow>(rows.size());
        for (Academic_Performance__c ap : rows) {
            result.add(new PerformanceRow(ap));
        }
        return result;
    }

    /**
     * Fetch a single Academic_Performance__c by Id.
     * @param performanceId Required record Id
     */
    @AuraEnabled(cacheable=true)
    public static PerformanceRow getPerformanceById(Id performanceId) {
        if (performanceId == null) {
            return null;
        }
        Academic_Performance__c ap = [
            SELECT Id, Name, Mentee__c, Course_Code__c, Course_Name__c,
                   CAT_1__c, CAT_2__c, CAT_3__c, Internal__c, ESE__c, Semester__c, semester_activities__c
            FROM Academic_Performance__c
            WHERE Id = :performanceId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
        return new PerformanceRow(ap);
    }

    private static String buildOrderByClause(SORT_FIELD field, Boolean asc) {
        String direction = asc ? 'ASC' : 'DESC';
        switch on field {
            when NAME {
                return 'ORDER BY Name ' + direction + ' NULLS LAST';
            }
            when COURSE_CODE__C {
                return 'ORDER BY Course_Code__c ' + direction + ' NULLS LAST';
            }
            when COURSE_NAME__C {
                return 'ORDER BY Course_Name__c ' + direction + ' NULLS LAST';
            }
            when SEMESTER__C {
                return 'ORDER BY Semester__c ' + direction + ' NULLS LAST';
            }
        }
        return 'ORDER BY Name ' + direction + ' NULLS LAST';
    }
}
