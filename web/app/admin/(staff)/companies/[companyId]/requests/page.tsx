import CompanyPage from "../../../../../company/(member)/[companyId]/requests/page";

/** The company's "Requests sent" page, shown inside the admin panel; its links stay here. */
export default async function AdminCompanyRequests(props: PageProps<"/admin/companies/[companyId]/requests">) {
  const { companyId } = await props.params;
  return <CompanyPage {...props} base={`/admin/companies/${companyId}`} />;
}
