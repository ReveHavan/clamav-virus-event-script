#!/bin/bash

PATH=/usr/bin

USERID=1000 # The ID of the user to be notified
ADDRESS=/run/user/${USERID}
WORKING_DIR="/home/clamav"
QUARANTINE_PATH="${WORKING_DIR}/quarantine"

if [ ! -d "${WORKING_DIR}" ]; then
    mkdir "${WORKING_DIR}"
fi
if [ ! -d "${QUARANTINE_PATH}" ]; then
    mkdir "${QUARANTINE_PATH}"
fi
if [ ! -e "${WORKING_DIR}/whitelist.txt" ]; then
    touch "${WORKING_DIR}/whitelist.txt"
fi
if [ ! -e "${WORKING_DIR}/quarantined.txt" ]; then
    touch "${WORKING_DIR}/quarantined.txt"
fi

ALERT="Signature detected by clamav: $CLAM_VIRUSEVENT_VIRUSNAME in $CLAM_VIRUSEVENT_FILENAME"

# If the detected file is not whitelisted
if [ -z $(awk '$0 == "'${CLAM_VIRUSEVENT_FILENAME}'"' "${WORKING_DIR}/whitelist.txt") ]; then

    # Notify the user and wait for user input
    NOTIFY_ACTION=$(/usr/bin/sudo -u "#$USERID" DBUS_SESSION_BUS_ADDRESS="unix:path=$ADDRESS/bus" PATH=${PATH} \
        /usr/bin/notify-send -u normal -i /usr/share/doc/ClamAV/html/favicon.png -a ClamAV --action=quarantine=Quarantine --action=whitelist=Whitelist "Virus found!" "$ALERT")

    # If user responded
    if [ ! -z $NOTIFY_ACTION ]; then

        # If user clicked Whitelist
        if [ $NOTIFY_ACTION = "whitelist" ]; then

            # Add file path to whitelist if not already
            if [ -z $(awk '$0 == "'${CLAM_VIRUSEVENT_FILENAME}'"' "${WORKING_DIR}/whitelist.txt") ]; then
                echo $CLAM_VIRUSEVENT_FILENAME >> "${WORKING_DIR}/whitelist.txt"
            fi

        # If user clicked Quarantine
        elif [ $NOTIFY_ACTION = "quarantine" ]; then

            #VIRUS_DIR="$(dirname "${CLAM_VIRUSEVENT_FILENAME}")" ; VIRUS_FILE="$(basename "${CLAM_VIRUSEVENT_FILENAME}")"

            # Create a mirror directory to move the virus into
            # if [ ! -d "${QUARANTINE_PATH}${VIRUS_DIR}" ]; then
            #     mkdir -p "${QUARANTINE_PATH}${VIRUS_DIR}"
            # fi

            RANDFILE=$(cat /dev/random | tr -cd [:alnum:] | head -c 32)
            DATE=$(date +%Y-%m-%d_%H%M%S)

            # Move the virus into the quarantine folder and rename it to random 32 alphanumeric characters
            sudo -u root mv "$CLAM_VIRUSEVENT_FILENAME" "${QUARANTINE_PATH}/${RANDFILE}"

            # Add original file path to quarantine list
            echo -e ${DATE}'\t'${RANDFILE}'\t'${CLAM_VIRUSEVENT_FILENAME} >> "${WORKING_DIR}/quarantined.txt"
        fi
    fi
fi



# Send an alert to all graphical users.
# for ADDRESS in /run/user/*; do
#     USERID=${ADDRESS#/run/user/}
#     /usr/bin/sudo -u "#$USERID" DBUS_SESSION_BUS_ADDRESS="unix:path=$ADDRESS/bus" PATH=${PATH} \
#         /usr/bin/notify-send -u normal -i dialog-warning "Virus found!" "$ALERT"
# done