export const systemRoles = [
  'administrator',
  'barangay_nurse',
] as const

export type SystemRole = typeof systemRoles[number]

export const roleNavigation: Record<SystemRole, readonly string[]> = {
  administrator: [
    '/app', '/app/health-map', '/app/ncd-records',
    '/app/ncd-information', '/app/about', '/app/contact-support',
    '/app/users', '/app/activity', '/app/profile', '/app/settings',
  ],
  barangay_nurse: [
    '/app', '/app/health-map', '/app/ncd-information', '/app/ncd-records',
    '/app/about', '/app/contact-support', '/app/activity', '/app/profile', '/app/settings',
  ],
}

export function isSystemRole(value: string): value is SystemRole {
  return systemRoles.some(role => role === value)
}

export function canAccessRolePath(role: string, path: string): boolean {
  return isSystemRole(role) && roleNavigation[role].includes(path)
}
