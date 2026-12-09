# frozen_string_literal: true

require 'solidus_starter_frontend_spec_helper'

RSpec.describe 'Storefront locale for a new visitor', type: :request do
  include_context 'fr locale'

  let!(:store) { create(:store) }

  def page_locale
    response.body[/<html lang="([^"]+)"/, 1]
  end

  it "uses the default locale, not the one a previous request left on the thread" do
    # Simulates a previous request on the same Puma thread served in French.
    I18n.locale = :fr

    get products_path

    expect(page_locale).to eq 'en'
    expect(session[:locale].to_s).to eq 'en'
  end

  it 'still honours an explicitly requested locale' do
    get products_path, params: { locale: 'fr' }

    expect(page_locale).to eq 'fr'
  end
end
