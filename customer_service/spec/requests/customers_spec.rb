require "rails_helper"

RSpec.describe "Customers API", type: :request do
  it "returns customer" do
    create(:customer, id: 1, orders_count: 0)

    get "/customers/1"

    expect(response).to have_http_status(:ok)
    json = JSON.parse(response.body)
    expect(json["id"]).to eq(1)
    expect(json["customer_name"]).to eq("Ana Gomez")
    expect(json["orders_count"]).to eq(0)
  end

  it "returns 404 when customer does not exist" do
    get "/customers/999"

    expect(response).to have_http_status(:not_found)
  end
end

