document.addEventListener('DOMContentLoaded', () => {
    function createElement(id, duration, imageSrc) {
        const container = document.querySelector('.circularProgressContainer');
        const listItem = document.createElement('div');
        listItem.className = 'list-item';
        listItem.id = `loading-item-${id}`;
        listItem.innerHTML = `
            <svg class="circularProgress" width="200" height="200">
                <circle class="loadingCircle-ctn" cx="100" cy="100" r="40" stroke-width="10" fill="transparent" />
                <circle class="loadingCircle" id="progressBar-${id}" cx="100" cy="100" r="40" stroke-width="7" stroke-linecap="round" fill="transparent"/>
            </svg>
            <text class="percentage" id="percentage-${id}">0%</text>
            <div class="bg-image">
                <img src="${imageSrc}" alt="">
            </div>
        `;
        container.appendChild(listItem);
        
        setTimeout(() => {
            listItem.classList.add('fade-in');
            updateProgress(id, 0);
        }, 10); 

        updateProgress(id, 0);
        if (duration > 0) {
            let currentPercent = 0;
            const interval = setInterval(() => {
                currentPercent++;
                updateProgress(id, currentPercent);
                if (currentPercent >= 100) {
                    clearInterval(interval);
                }
            }, (duration * 1000) / (100 - 0));
        }
    }

    function updateProgress(id, percent) {
        const progressBar = document.getElementById(`progressBar-${id}`);
        const percentageText = document.getElementById(`percentage-${id}`);
        const listItem = document.getElementById(`loading-item-${id}`);
    
        if (!progressBar || !percentageText || !listItem) return; 
    
        const totalLength = Math.PI * (45 * 2);
        const offset = totalLength - (totalLength * (percent / 100));
    
        progressBar.style.strokeDasharray = totalLength;
        progressBar.style.strokeDashoffset = offset;
        percentageText.textContent = `${percent}%`;
    
        if (percent >= 100) {
            listItem.classList.add('fade-out');
            listItem.addEventListener('transitionend', function(event) {
                const opacity = window.getComputedStyle(listItem).getPropertyValue('opacity');
                if (opacity === '0') {
                    listItem.remove();
                    $.post('https://mythic_progbar/actionFinish', JSON.stringify({ index: id }));
                }
            });
        }
    }
    

    function deleteElement(id) {
        const listItem = document.getElementById(`loading-item-${id}`);

        listItem.classList.add('fade-out');

        listItem.addEventListener('transitionend', function(event) {
            const opacity = window.getComputedStyle(listItem).getPropertyValue('opacity');
            if (opacity === '0') {
                listItem.remove();
            }
        });
    }

    window.addEventListener('message', function(event) {
        var eventData = event.data
        if (eventData.target == "show") {
            createElement(eventData.index, eventData.duration, eventData.imageSrc);
        } else if (eventData.target == "hide") {
            deleteElement(eventData.index)
        }
    });
});