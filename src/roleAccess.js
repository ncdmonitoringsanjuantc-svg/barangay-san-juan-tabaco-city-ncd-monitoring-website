export const systemRoles = [
    'administrator',
    'barangay_nurse',
];
export const roleNavigation = {
    administrator: [
        '/app', '/app/health-map', '/app/ncd-records',
        '/app/ncd-information', '/app/about', '/app/contact-support',
        '/app/users', '/app/activity', '/app/profile', '/app/settings',
    ],
    barangay_nurse: [
        '/app', '/app/health-map', '/app/ncd-information', '/app/ncd-records',
        '/app/about', '/app/contact-support', '/app/activity', '/app/profile', '/app/settings',
    ],
};
export function isSystemRole(value) {
    return systemRoles.some(role => role === value);
}
export function canAccessRolePath(role, path) {
    return isSystemRole(role) && roleNavigation[role].includes(path);
}
