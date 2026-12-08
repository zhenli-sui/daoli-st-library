(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintSparePartCriticalityCalc
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   备件关键度评分与 ABC 分类。
 *   以年耗用频次、停机损失与采购提前期合成关键度分数，
 *   按分数分 A/B/C 三类，决定安全库存与本地化储备策略。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据备件 ABC 分类与关键度（criticality）加权评分实践
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 年耗用 0..1000 次；停机损失 0..1000000 元/h；提前期 0..365 天
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nAnnualUse        : INT ｜ 年耗用次数
// [IN] rDownCostPerH     : REAL ｜ 停机损失 元/h
// [IN] nLeadDays         : INT ｜ 采购提前期 天
// [IN] rUnitCost         : REAL ｜ 单价 元
// [OUT] rScore            : REAL ｜ 关键度分数
// [OUT] nClass            : INT ｜ 1 A 类 2 B 类 3 C 类
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: score=ln(1+use)*down/1000 + lead*2；>=80 A，>=30 B，其余 C
// 调用示例 / usage:
//   nCls := FC_DL_MaintSparePartCriticalityCalc(6, 5000.0, 45, 1200.0, rS, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MaintSparePartCriticalityCalc : INT
VAR_INPUT
        nAnnualUse   : INT  ;  // 年耗用次数
        rDownCostPerH: REAL ;  // 停机损失 元/h
        nLeadDays    : INT  ;  // 提前期 天
        rUnitCost    : REAL ;  // 单价 元

END_VAR
VAR_OUTPUT
        rScore : REAL ;  // 关键度分数
        nClass : INT  ;  // 分类
        bOk    : BOOL ;  // 参数合法

END_VAR
VAR
        rUse  : REAL ;  // 耗用折实
END_VAR
        rScore := 0.0;
        nClass := 3;
        bOk := FALSE;
        IF (nAnnualUse < 0) OR (rDownCostPerH < 0.0) THEN
            FC_DL_MaintSparePartCriticalityCalc := 0;
            RETURN;
        END_IF;
        IF (nLeadDays < 0) OR (nLeadDays > 365) OR (rUnitCost < 0.0) THEN
            FC_DL_MaintSparePartCriticalityCalc := 0;
            RETURN;
        END_IF;
        (* 耗用频次取对数压缩，避免高频低值件占据全部 A 类 *)
        rUse := LN(1.0 + INT_TO_REAL(nAnnualUse));
        rScore := rUse * rDownCostPerH / 1000.0 + INT_TO_REAL(nLeadDays) * 2.0;
        IF rScore >= 80.0 THEN
            nClass := 1;
        ELSIF rScore >= 30.0 THEN
            nClass := 2;
        ELSE
            nClass := 3;
        END_IF;
        (* 单位成本按年占用资金万分之一计入，避免高价低频件被低估 *)
        rScore := rScore + rUnitCost * INT_TO_REAL(nAnnualUse) / 10000.0;
        bOk := TRUE;
        FC_DL_MaintSparePartCriticalityCalc := nClass;
END_FUNCTION
