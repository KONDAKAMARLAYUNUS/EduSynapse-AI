
// Mirrors the backend SecurityConfig.
const WRITE = {
  branches: ['ADMIN'],
  courses: ['ADMIN'],
  students: ['ADMIN', 'BRANCH_MANAGER'],
  faculty: ['ADMIN', 'BRANCH_MANAGER'],
  attendance: ['ADMIN', 'BRANCH_MANAGER', 'FACULTY'],
};

export const canWrite = (role, resource) =>
  (WRITE[resource] || []).includes(role);

const PAGES = {
  '/dashboard': ['ADMIN', 'BRANCH_MANAGER'],
  '/branches': ['ADMIN'],
  '/students': ['ADMIN', 'BRANCH_MANAGER'],
  '/faculty': ['ADMIN', 'BRANCH_MANAGER'],
  '/courses': ['ADMIN'],
  '/attendance': ['ADMIN', 'BRANCH_MANAGER', 'FACULTY'],
  '/notifications': ['ADMIN'],
};

export const canAccess = (role, path) =>
  (PAGES[path] || []).includes(role);

export const portalLabel = (role) =>
  ({
    ADMIN: 'Admin Console',
    BRANCH_MANAGER: 'Manager Portal',
    FACULTY: 'Faculty Portal',
  }[role] || '');

export const landingPath = (role) =>
  role === 'FACULTY' ? '/attendance' : '/dashboard';

export const roleLabel = (role) =>
  ({
    ADMIN: 'Administrator',
    BRANCH_MANAGER: 'Branch Manager',
    FACULTY: 'Faculty',
  }[role] || role);
