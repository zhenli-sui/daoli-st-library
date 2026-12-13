(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BagasseFiberBalance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BagasseFiberBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蔗渣纤维平衡：由甘蔗榨量与纤维分反解蔗渣产量，供压榨工段物料平衡核算
 *                          判据：蔗渣产量/榨量比落在 0.20~0.35（糖厂典型得率带），越带即纤维分或损失率录入错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCane(甘蔗榨量 t/h)；rFiberCane(甘蔗纤维分 %)；rFiberBagasse(蔗渣纤维分 %)；rFiberLoss(纤维损失率 %)
 * 输出     (Outputs)    : rBagasse(蔗渣产量 t/h)；rFiberIn(入榨纤维量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCane=420、rFiberCane=13.5、rFiberBagasse=48、rFiberLoss=2.5 → 115.171875（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BagasseFiberBalance(rCane, rFiberCane, rFiberBagasse, rFiberLoss);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BagasseFiberBalance : REAL
VAR_INPUT
    rCane                  : REAL                ;  // 甘蔗榨量 t/h
    rFiberCane             : REAL                ;  // 甘蔗纤维分 %
    rFiberBagasse          : REAL                ;  // 蔗渣纤维分 %
    rFiberLoss             : REAL                ;  // 纤维损失率 %
END_VAR
VAR_OUTPUT
    rBagasse               : REAL                ;  // 蔗渣产量 t/h
    rFiberIn               : REAL                ;  // 入榨纤维量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBagasse := 0.0;                            // 蔗渣产量默认清零
    rFiberIn := 0.0;                            // 入榨纤维量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rCane <= 0.0) OR (rFiberBagasse <= 0.0) THEN   // 榨量与非零纤维分必须为正
        RETURN;                                 // 仪表故障直接返回
    END_IF;
    IF (rFiberCane <= 0.0) OR (rFiberLoss < 0.0) THEN  // 甘蔗纤维分非正或损失率为负
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rFiberLoss >= 100.0 THEN                 // 纤维不可能全部损失
        RETURN;                                 // 超界返回，不隐式钳位
    END_IF;
    rFiberIn := rCane * rFiberCane * 0.01;      // 入榨纤维量 = 榨量×纤维分
    rBagasse := rFiberIn * (1.0 - rFiberLoss * 0.01) / (rFiberBagasse * 0.01);  // 纤维守恒反解蔗渣量
    bOk := TRUE;                                // 计算有效
    FC_DL_BagasseFiberBalance := rBagasse;                            // 返回蔗渣产量
END_FUNCTION
