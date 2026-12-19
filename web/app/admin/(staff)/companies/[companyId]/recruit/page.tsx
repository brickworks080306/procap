import CompanyPage from "../../../../../company/(member)/[companyId]/recruit/page";

/** The company's "Find associates" page, shown inside the admin panel; its links stay here. */
export default async function AdminCompanyRecruit(props: PageProps<"/admin/companies/[companyId]/recruit">) {
  const { companyId } = await props.params;
  return <CompanyPage {...props} base={`/admin/companies/${companyId}`} />;
}
