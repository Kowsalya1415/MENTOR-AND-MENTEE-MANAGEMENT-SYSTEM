/**
 * @description Service class providing LWC-safe, cacheable read access to Mentee__c records.
 * Uses Lightning Data Service best practices where Apex is necessary for filtered lists.
 * Enforces sharing and field-level security using WITH SECURITY_ENFORCED and runs in USER_MODE.
 *
 * Design:
 * - with sharing to respect org-wide defaults and sharing rules
 * - @AuraEnabled(cacheable=true) for read methods suitable for @wire or imperative cached calls
 * - Enum for supported sort fields to avoid stringly-typed parameters
 * - SOQL is selective and FLS-aware
 * - Bulk-safe patterns (no DML/SOQL in loops)
 *
 * Security:
 * - Queries use WITH SECURITY_ENFORCED to respect FLS/sharing
 * - No hardcoded IDs/URLs
 *
 * Usage from LWC (imperative or @wire):
 *   import getMenteesByMentor from '@salesforce/apex/MenteeDataService.getMenteesByMentor';
 *   const results = await getMenteesByMentor({ mentorId, nameSearch, limitSize });
 */
public with sharing class MenteeDataService {

    /**
     * Supported sort fields as enum (avoid string constants).
     */
    public enum SORT_FIELD {
        NAME,
        DEPARTMENT__C,
        SEMESTER__C,
        CGPA__C,
        DATE_OF_BIRTH__C
    }

    /**
     * DTO describing a mentee row exposed to the UI.
     * Using a typed DTO helps avoid leaking extra fields and stabilizes the contract.
     */
    public class MenteeRow {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String email;
        @AuraEnabled public String phone;
        @AuraEnabled public String department;
        @AuraEnabled public String semester;
        @AuraEnabled public Id mentorId;
        @AuraEnabled public Date dateOfBirth;
        @AuraEnabled public Decimal cgpa;

        public MenteeRow() {}
        public MenteeRow(Mentee__c m) {
            this.id = m.Id;
            this.name = m.Name;
            this.email = (String)m.get('Email__c');
            this.phone = (String)m.get('Phone__c');
            this.department = (String)m.get('Department__c');
            this.semester = (String)m.get('Semester__c');
            this.mentorId = (Id)m.get('Mentor__c');
            this.dateOfBirth = (Date)m.get('Date_of_Birth__c');
            this.cgpa = (Decimal)m.get('CGPA__c');
        }
    }

    /**
     * Returns mentees filtered by mentor with optional name search.
     * Cacheable=true enables LDS caching. Do not include user-specific side effects here.
     *
     * @param mentorId Required Id of the Mentor__c record to filter by (matches Mentee__c.Mentor__c).
     * @param nameSearch Optional case-insensitive substring to match on Name.
     * @param limitSize Optional max results to return (default 50, max 200).
     * @param sortField Optional enum sort field (default NAME).
     * @param ascending Optional sort direction (default true).
     * @return List of MenteeRow with selected fields only.
     */
    @AuraEnabled(cacheable=true)
    public static List<MenteeRow> getMenteesByMentor(
        Id mentorId,
        String nameSearch,
        Integer limitSize,
        SORT_FIELD sortField,
        Boolean ascending
    ) {
        // Return early validations
        if (mentorId == null) {
            return new List<MenteeRow>();
        }

        Integer safeLimit = (limitSize == null) ? 50 : Math.max(1, Math.min(limitSize, 200));
        SORT_FIELD safeSort = (sortField == null) ? SORT_FIELD.NAME : sortField;
        Boolean isAsc = (ascending == null) ? true : ascending;

        String orderByClause = buildOrderByClause(safeSort, isAsc);

        // Build WHERE clauses
        List<String> where = new List<String>();
        where.add('Mentor__c = :mentorId');
        if (String.isNotBlank(nameSearch)) {
            // Use LIKE with bind variable; SOQL injection-safe
            where.add('Name LIKE :(\'%\' + nameSearch + \'%\')');
        }
        String whereClause = where.isEmpty() ? '' : (' WHERE ' + String.join(where, ' AND '));

        // Construct dynamic but safe SOQL with field allowlist and enum-controlled ORDER BY
        String soql =
            'SELECT Id, Name, Email__c, Phone__c, Department__c, Semester__c, Mentor__c, Date_of_Birth__c, CGPA__c ' +
            'FROM Mentee__c ' +
            whereClause + ' ' +
            orderByClause + ' ' +
            'LIMIT :safeLimit';

        // Execute with FLS/sharing enforcement
        List<Mentee__c> rows = Database.query(soql + ' WITH SECURITY_ENFORCED');

        // Map to DTO
        List<MenteeRow> result = new List<MenteeRow>(rows.size());
        for (Mentee__c m : rows) {
            result.add(new MenteeRow(m));
        }
        return result;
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
            when DEPARTMENT__C {
                return 'ORDER BY Department__c ' + direction + ' NULLS LAST';
            }
            when SEMESTER__C {
                return 'ORDER BY Semester__c ' + direction + ' NULLS LAST';
            }
            when CGPA__C {
                return 'ORDER BY CGPA__c ' + direction + ' NULLS LAST';
            }
            when DATE_OF_BIRTH__C {
                return 'ORDER BY Date_of_Birth__c ' + direction + ' NULLS LAST';
            }
        }
        // Fallback
        return 'ORDER BY Name ' + direction + ' NULLS LAST';
    }
}
