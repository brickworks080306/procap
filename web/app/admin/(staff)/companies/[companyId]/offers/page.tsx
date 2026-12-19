import CompanyPage from "../../../../../company/(member)/[companyId]/offers/page";

/** The company's "Offers and targets" page, shown inside the admin panel; its links stay here. */
export default async function AdminCompanyOffers(props: PageProps<"/admin/companies/[companyId]/offers">) {
  const { companyId } = await props.params;
  return <CompanyPage {...props} base={`/admin/companies/${companyId}`} />;
}
