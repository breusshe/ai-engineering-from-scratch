# Colours and message helpers shared by the scripts in every lesson's scratch/
# folder. It isn't run on its own. _output.sh loads it, so any script that
# loads _output.sh can use these. A script that doesn't want logging can load
# this file on its own with ". path/to/scratch/_colors.sh".
#
# The colour codes are printed even when the output goes to a file:
# _output.sh sends everything through tee, so a "only on a terminal" check
# would always turn them off. "less -R output.out" shows them in colour.

YELLOW='\033[1;33m'
CYAN='\033[1;4;36m'
NC='\033[0m' # no color

# A section title in bold, underlined cyan: *** title ***
heading() { echo -e "${CYAN}*** $1 ***${NC}"; }

# A status message in bold yellow, such as "already installed".
info_heading() { echo -e "${YELLOW} $1 ${NC}"; }
