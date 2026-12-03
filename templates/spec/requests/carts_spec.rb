# frozen_string_literal: true

require 'solidus_starter_frontend_spec_helper'

RSpec.describe 'Cart', type: :request do
  let!(:store) { create(:store) }
  let(:variant) { create(:variant) }

  context '#edit' do
    context 'when guest user', with_guest_session: true do
      let(:order) { create(:order, user: nil, store: store) }

      it 'renders the cart' do
        get cart_path

        expect(flash[:error]).to be_nil
        expect(response).to be_ok
      end
    end

    context 'when logged in user', with_signed_in_user: true do
      let(:user) { create(:user) }

      it "builds a new valid order with complete meta-data" do
        get cart_path

        order = assigns[:order]

        aggregate_failures do
          expect(order).to be_valid
          expect(order).not_to be_persisted
          expect(order.store).to be_present
          expect(order.user).to eq(user)
          expect(order.created_by).to eq(user)
        end
      end
    end
  end

  context "#update" do
    let(:order) { create(:order_with_line_items, user: nil, store: store) }

    context "when authorization", with_guest_session: true do
      it "renders the edit view (on failure)" do
        # email validation is only after address state
        order.update_column(:state, "delivery")
        patch cart_path, params: { order: { email: "" } }
        expect(response).to render_template :show
      end

      it "redirects to cart path (on success)" do
        patch cart_path, params: { order: { email: 'test@email.com' } }
        expect(response).to redirect_to(cart_path)
      end

      it "advances the order if :checkout button is pressed" do
        expect do
          patch cart_path, params: { checkout: true }
        end.to change { order.reload.state }.from('cart').to('address')

        expect(response).to redirect_to checkout_state_path('address')
      end

      context "when submitting a variant id for new and existing line items" do
        let(:line_item) { order.line_items.first }
        let(:new_variant) { create(:variant) }
        let(:new_line_item_variant) { create(:variant) }
        let(:params) do
          {
            order: {
              line_items_attributes: {
                "0" => { id: line_item.id, variant_id: new_variant.id },
                "1" => { variant_id: new_line_item_variant.id, quantity: 1 }
              }
            }
          }
        end

        it "doesn't change the variant on the existing line item" do
          expect { patch cart_path, params: params }.not_to change { line_item.reload.variant_id }
        end

        it "creates a new line item" do
          expect { patch cart_path, params: params }
            .to change { order.reload.line_items.count }
            .by(1)

          expect(order.line_items.last.variant).to eq(new_line_item_variant)
        end
      end
    end
  end

  context "#empty", with_guest_session: true do
    let(:order) { create(:order_with_line_items, user: nil, store: store) }

    it "destroys line items in the current order" do
      put empty_cart_path

      expect(response).to redirect_to(cart_path)
      expect(order.reload.line_items).to be_blank
    end
  end

  context "when line items quantity is 0", with_guest_session: true do
    let(:order) { create(:order_with_line_items, user: nil, store: store) }
    let(:line_item) { order.line_items.first }

    it "removes line items on update" do
      expect(order.line_items.count).to eq 1

      patch cart_path, params: { order: { line_items_attributes: { "0" => { id: line_item.id, quantity: 0 } } } }

      expect(order.reload.line_items.count).to eq 0
    end
  end
end
