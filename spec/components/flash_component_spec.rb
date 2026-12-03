require 'rails_helper'

RSpec.describe FlashComponent, type: :component do
  describe '#view_template' do
    it 'renders nothing when flash is empty' do
      component = FlashComponent.new(flash: {})
      html = view_context.render(component)

      expect(html).to be_empty
    end

    it 'drops the toast below the iOS status bar' do
      html = view_context.render(FlashComponent.new(flash: { notice: 'Salvo!' }))

      expect(html).to include('fixed top-[calc(env(safe-area-inset-top)+1rem)] right-4 z-50')
    end

    it 'renders success flash message' do
      flash = { notice: 'Operação realizada com sucesso!' }
      component = FlashComponent.new(flash: flash)
      html = view_context.render(component)

      expect(html).to include('bg-green-600')
      expect(html).to include('Operação realizada com sucesso!')
      expect(html).to include('data-controller="flash"')
    end

    it 'renders error flash message' do
      flash = { alert: 'Erro ao processar' }
      component = FlashComponent.new(flash: flash)
      html = view_context.render(component)

      expect(html).to include('bg-red-600')
      expect(html).to include('Erro ao processar')
    end

    it 'renders multiple flash messages' do
      flash = { notice: 'Sucesso!', alert: 'Atenção!' }
      component = FlashComponent.new(flash: flash)
      html = view_context.render(component)

      expect(html).to include('Sucesso!')
      expect(html).to include('Atenção!')
    end

    it 'renders with animate-slide-down class' do
      flash = { notice: 'Test' }
      component = FlashComponent.new(flash: flash)
      html = view_context.render(component)

      expect(html).to include('animate-slide-down')
    end

    it 'renders blue for unknown flash type' do
      flash = { info: 'Informação' }
      component = FlashComponent.new(flash: flash)
      html = view_context.render(component)

      expect(html).to include('bg-blue-600')
      expect(html).to include('Informação')
    end

    it 'renders the undo toast for the undo key' do
      flash = { undo: { 'name' => 'Troca de óleo', 'km' => 160_928, 'count' => 3, 'path' => '/maintenances/5/mark_done', 'restore' => { '12' => 155_600 } } }
      component = FlashComponent.new(flash: flash)
      html = view_context.render(component)

      expect(html).to include('bg-slate-900')
    end

    it 'renders the muted toast for the muted key' do
      flash = { muted: { 'kind' => 'log_reminder' } }
      component = FlashComponent.new(flash: flash)
      html = view_context.render(component)

      expect(html).to include('text-blue-300')
    end

    it 'renders the pill toast for the pill key' do
      component = FlashComponent.new(flash: { pill: 'Foto removida' })
      html = view_context.render(component)

      expect(html).to include('rounded-2xl shadow-lg')
      expect(html).to include('Foto removida')
    end
  end
end
