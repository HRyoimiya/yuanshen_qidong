export function allowLogin(e, admins) {
  return e.message_type === 'private' && e.sub_type === 'friend' &&
    admins.length === 1 && Number(admins[0]) === Number(e.user_id)
}
