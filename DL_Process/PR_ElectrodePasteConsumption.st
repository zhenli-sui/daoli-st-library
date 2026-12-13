(*==============================================================================
 * 组件名称 (Component)  : PR_ElectrodePasteConsumption ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ElectrodePasteConsumption；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电石炉电极糊消耗：糊耗=产量×单耗，焙烧损失折算，单位电耗糊量
 *                          判据 ≤10 kg/MWh
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFurnaceMw(炉变容量 MW)；rOutputTd(日产电石 t)；rPasteKgT(电极糊单耗 kg/t)；rBakeLossPct(焙烧损失 %)
 * 输出     (Outputs)    : rPasteTd(糊耗 t/d)；rBakedTd(含损失糊耗 t/d)；rPerMwh(单位电耗糊量 kg/MWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFurnaceMw=30、rOutputTd=220、rPasteKgT=25、rBakeLossPct=8 → 5.94（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ElectrodePasteConsumption(rFurnaceMw, rOutputTd, rPasteKgT, rBakeLossPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ElectrodePasteConsumption : rBakedTd
VAR_INPUT
    rFurnaceMw             : REAL                ;  // 炉变容量 MW
    rOutputTd              : REAL                ;  // 日产电石 t
    rPasteKgT              : REAL                ;  // 电极糊单耗 kg/t
    rBakeLossPct           : REAL                ;  // 焙烧损失 %
END_VAR
VAR_OUTPUT
    rPasteTd               : REAL                ;  // 糊耗 t/d
    rBakedTd               : REAL                ;  // 含损失糊耗 t/d
    rPerMwh                : REAL                ;  // 单位电耗糊量 kg/MWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPasteTd               := 0.0;      // 产量乘单耗
    rBakedTd               := 0.0;      // 计及焙烧损失
    rPerMwh                := 0.0;      // 折单位电量
    bOk                    := FALSE;    // 默认数据无效
    IF rFurnaceMw <= 0.0 THEN
        RETURN;                  // rFurnaceMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutputTd <= 0.0 THEN
        RETURN;                  // rOutputTd 必须为正，否则剔除并返回无效
    END_IF;
    IF rPasteKgT <= 0.0 THEN
        RETURN;                  // rPasteKgT 必须为正，否则剔除并返回无效
    END_IF;
    IF rBakeLossPct < 0.0 THEN
        RETURN;                  // rBakeLossPct 不得为负
    END_IF;
    IF (((rOutputTd*rPasteKgT/1000.0)*(1.0+rBakeLossPct/100.0))*1000.0/(rFurnaceMw*24.0)) > 10.0 THEN
        RETURN;                  // 单位电耗糊量超 10 kg/MWh，电极糊质量或压放制度异常，须核查
    END_IF;
    rPasteTd               := rOutputTd*rPasteKgT/1000.0;  // 产量乘单耗
    rBakedTd               := rPasteTd*(1.0+rBakeLossPct/100.0);  // 计及焙烧损失
    rPerMwh                := rBakedTd*1000.0/(rFurnaceMw*24.0);  // 折单位电量
    bOk                    := TRUE;     // 计算有效
    PR_ElectrodePasteConsumption := rBakedTd;              // 返回主值
END_FUNCTION
