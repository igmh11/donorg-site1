(() => {
  const nav = document.getElementById('nav');
  const toggle = document.querySelector('.mobile-toggle');
  if (toggle && nav) {
    toggle.addEventListener('click', () => {
      nav.classList.toggle('open');
      toggle.setAttribute('aria-expanded', nav.classList.contains('open') ? 'true' : 'false');
    });
    nav.querySelectorAll('a').forEach(a => a.addEventListener('click', () => {
      nav.classList.remove('open'); toggle.setAttribute('aria-expanded', 'false');
    }));
  }

  const grid = document.getElementById('vacancyGrid');
  if (!grid || !Array.isArray(window.VACANCIES)) return;
  const search = document.getElementById('vacancySearch');
  const filter = document.getElementById('departmentFilter');
  const count = document.getElementById('resultCount');
  const esc = value => String(value).replace(/[&<>"']/g, ch => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[ch]));
  function render() {
    const q = search.value.trim().toLocaleLowerCase('ru');
    const dep = filter.value;
    const found = window.VACANCIES.filter(v => (!dep || v.d === dep) && (!q || [v.t,v.d,v.p,v.o,v.r].join(' ').toLocaleLowerCase('ru').includes(q)));
    count.textContent = `Найдено вакансий: ${found.length} из ${window.VACANCIES.length}`;
    if (!found.length) { grid.innerHTML = '<div class="empty">По вашему запросу вакансии не найдены. Измените поисковую фразу или фильтр.</div>'; return; }
    grid.innerHTML = found.map((v, i) => `<details class="vacancy"><summary><span><span class="dept">${esc(v.d)}</span>${esc(v.t)}</span></summary>${v.m ? '<span class="medical-badge">Только при наличии профильного образования</span>' : ''}<div class="vacancy-body"><h4>Назначение должности</h4><p>${esc(v.p)}</p><h4>Обязанности</h4><p>${esc(v.o)}</p><h4>Требования</h4><p>${esc(v.r)}</p></div></details>`).join('');
  }
  search.addEventListener('input', render);
  filter.addEventListener('change', render);
  render();
})();
