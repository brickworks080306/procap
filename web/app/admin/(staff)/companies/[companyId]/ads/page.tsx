import CompanyPage from "../../../../../company/(member)/[companyId]/ads/page";

/** The company's "Ads" page, shown inside the admin panel; its links stay here. */
export default async function AdminCompanyAds(props: PageProps<"/admin/companies/[companyId]/ads">) {
  const { companyId } = await props.params;
  return <CompanyPage {...props} base={`/admin/companies/${companyId}`} />;
}
