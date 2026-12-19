import CompanyPage from "../../../../../../company/(member)/[companyId]/ads/[boostId]/page";

/** The company's "Leads of one ad" page, shown inside the admin panel; its links stay here. */
export default async function AdminCompanyLeads(props: PageProps<"/admin/companies/[companyId]/ads/[boostId]">) {
  const { companyId } = await props.params;
  return <CompanyPage {...props} base={`/admin/companies/${companyId}`} />;
}
