import CompanyPage from "../../../../../../company/(member)/[companyId]/offers/[offerId]/page";

/** The company's "Who opted in" page, shown inside the admin panel; its links stay here. */
export default async function AdminOfferOptIns(props: PageProps<"/admin/companies/[companyId]/offers/[offerId]">) {
  const { companyId } = await props.params;
  return <CompanyPage {...props} base={`/admin/companies/${companyId}`} />;
}
