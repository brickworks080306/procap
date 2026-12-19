import CompanyPage from "../../../../company/(member)/[companyId]/page";

/** The company's "Overview" page, shown inside the admin panel; its links stay here. */
export default async function AdminCompanyOverview(props: PageProps<"/admin/companies/[companyId]">) {
  const { companyId } = await props.params;
  return <CompanyPage {...props} base={`/admin/companies/${companyId}`} />;
}
