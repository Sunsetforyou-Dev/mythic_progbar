document.addEventListener('DOMContentLoaded', () => {
    const progressIntervals = {};
    const fadeDurationMs = 450;
    const logo = "nui://nc_inventory/html/img/assets/logo.png";

    function clearProgressInterval(id) {
        const intervalId = progressIntervals[id];
        if (intervalId) {
            clearInterval(intervalId);
            delete progressIntervals[id];
        }
    }

    function createElement(id, duration, imageSrc) {
        const progressId = String(id || '');
        const container = document.querySelector('.circularProgressContainer');
        if (!container || !progressId) return;

        clearProgressInterval(progressId);
        const existingItem = document.getElementById(`loading-item-${progressId}`);
        if (existingItem) {
            existingItem.remove();
        }

        const listItem = document.createElement('div');
        listItem.className = 'list-item';
        listItem.id = `loading-item-${progressId}`;
        listItem.innerHTML = `
            <svg class="circularProgress" width="200" height="200">
                <circle class="loadingCircle-ctn" cx="100" cy="100" r="40" stroke-width="10" fill="transparent" />
                <circle class="loadingCircle" id="progressBar-${progressId}" cx="100" cy="100" r="40" stroke-width="7" stroke-linecap="round" fill="transparent"/>
            </svg>
            <text class="percentage" id="percentage-${progressId}">0%</text>
            <div class="bg-image">
                <img alt="">
            </div>
        `;
        const imageElement = listItem.querySelector(".bg-image img");
        if (imageElement) {
            imageElement.onerror = function () {
                this.onerror = null;
                this.src = logo;
            };
            imageElement.src = imageSrc || logo;
        }

        container.appendChild(listItem);

        setTimeout(() => {
            listItem.classList.add('fade-in');
            updateProgress(progressId, 0);
        }, 10);

        updateProgress(progressId, 0);

        const durationMs = Number(duration) * 1000;
        if (Number.isFinite(durationMs) && durationMs > 0) {
            const intervalStepMs = 50;
            let elapsedMs = 0;

            progressIntervals[progressId] = setInterval(() => {
                elapsedMs += intervalStepMs;
                const percent = Math.min(100, Math.floor((elapsedMs / durationMs) * 100));
                updateProgress(progressId, percent);

                if (percent >= 100) {
                    clearProgressInterval(progressId);
                }
            }, intervalStepMs);
        } else {
            updateProgress(progressId, 100);
        }
    }

    function updateProgress(id, percent) {
        const progressId = String(id || '');
        const progressBar = document.getElementById(`progressBar-${progressId}`);
        const percentageText = document.getElementById(`percentage-${progressId}`);
        const listItem = document.getElementById(`loading-item-${progressId}`);

        if (!progressBar || !percentageText || !listItem) return;

        const clampedPercent = Math.min(100, Math.max(0, Number(percent) || 0));

        const totalLength = Math.PI * (45 * 2);
        const offset = totalLength - (totalLength * (clampedPercent / 100));

        progressBar.style.strokeDasharray = totalLength;
        progressBar.style.strokeDashoffset = offset;
        percentageText.textContent = `${clampedPercent}%`;
    }


    function deleteElement(id) {
        const progressId = String(id || '');
        clearProgressInterval(progressId);

        const listItem = document.getElementById(`loading-item-${progressId}`);
        if (!listItem) return;

        let removed = false;
        const removeElement = () => {
            if (removed) return;
            removed = true;
            listItem.remove();
        };

        listItem.classList.add('fade-out');

        listItem.addEventListener('transitionend', removeElement, { once: true });
        setTimeout(removeElement, fadeDurationMs);
    }

    window.addEventListener('message', function (event) {
        const eventData = event.data || {};
        if (eventData.target === "show") {
            createElement(eventData.index, eventData.duration, eventData.imageSrc);
        } else if (eventData.target === "hide") {
            deleteElement(eventData.index);
        }
    });
});
