/* In a disposable ZFS guest with a logged-out user and a locked encrypted home:
 * cc test/zfs-login.c -o /tmp/zfs-login -lpam -lpam_misc
 * sudo /tmp/zfs-login USER    (enter the fixture user's login password)
 */
#include <pwd.h>
#include <security/pam_appl.h>
#include <security/pam_misc.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>

int main(int argc, char **argv) {
  struct passwd *user = argc == 2 ? getpwnam(argv[1]) : NULL;
  struct stat locked, authenticated, mounted;
  const char *home = user ? strdup(user->pw_dir) : NULL;
  if (!home || stat(home, &locked) != 0) {
    fprintf(stderr, "Expected a fixture user with an accessible home mountpoint\n");
    return 1;
  }
  struct pam_conv conversation = { misc_conv, NULL };
  pam_handle_t *pam = NULL;
  /* greetd establishes credentials for its greeter without authenticating. */
  int status = pam_start("greetd-greeter", "greeter", &conversation, &pam);
  if (status != PAM_SUCCESS) return 1;
  status = pam_setcred(pam, PAM_ESTABLISH_CRED);
  if (status != PAM_SUCCESS) fprintf(stderr, "greeter setcred: %s\n", pam_strerror(pam, status));
  pam_end(pam, status);
  if (status != PAM_SUCCESS) return 1;

  status = pam_start("omarchy-login", argv[1], &conversation, &pam);
  if (status != PAM_SUCCESS) return 1;
  status = pam_authenticate(pam, 0);
  if (status == PAM_SUCCESS) status = pam_acct_mgmt(pam, 0);
  if (status == PAM_SUCCESS &&
      (stat(home, &authenticated) || authenticated.st_dev != locked.st_dev)) {
    fprintf(stderr, "Home was mounted during authentication, before open_session\n");
    status = PAM_SESSION_ERR;
  }
  if (status == PAM_SUCCESS) status = pam_open_session(pam, 0);
  if (status == PAM_SUCCESS) {
    int home_mounted = stat(home, &mounted) == 0 && mounted.st_dev != locked.st_dev;
    status = pam_close_session(pam, 0);
    if (!home_mounted) {
      fprintf(stderr, "Login opened a session without mounting the encrypted home\n");
      status = PAM_SESSION_ERR;
    }
  }
  if (status != PAM_SUCCESS) fprintf(stderr, "%s\n", pam_strerror(pam, status));
  pam_end(pam, status);
  return status == PAM_SUCCESS ? 0 : 1;
}
