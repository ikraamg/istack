/* macOS charges a launchd job's file-access permission to the first non-Apple binary in its process chain, so git, ruby
   and herdr each prompted again whenever their path changed. This binary stays at one path and runs the job's real command. */
/* TCC knows an ad-hoc binary by its code hash: a rebuild needs the Full Disk Access grant again. */
#include <unistd.h>
#include <stdio.h>
int main(int argc, char **argv) {
  if (argc < 2) { fprintf(stderr, "usage: scheduled-shell <command> [args]\n"); return 64; }
  execvp(argv[1], argv + 1);
  perror(argv[1]);
  return 127;
}
