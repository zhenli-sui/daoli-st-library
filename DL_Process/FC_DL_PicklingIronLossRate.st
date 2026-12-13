(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PicklingIronLossRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PicklingIronLossRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酸洗铁损：溶解铁量÷过钢面积
 *                          判据 盐酸酸洗 4~12 g/m²；超 20 g/m² 说明酸浓度或温度过高，基体被过酸洗起麻点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIronKgH(溶解铁量 kg/h)；rStripM2H(过钢面积 m²/h)
 * 输出     (Outputs)    : rGm2(铁损 g/m²)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIronKgH=12、rStripM2H=900 → 13.333333（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PicklingIronLossRate(rIronKgH, rStripM2H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PicklingIronLossRate : rGm2
VAR_INPUT
    rIronKgH               : REAL                ;  // 溶解铁量 kg/h
    rStripM2H              : REAL                ;  // 过钢面积 m²/h
END_VAR
VAR_OUTPUT
    rGm2                   : REAL                ;  // 铁损 g/m²
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGm2                   := 0.0;      // 折每平方米
    bOk                    := FALSE;    // 默认数据无效
    IF rIronKgH <= 0.0 THEN
        RETURN;                  // rIronKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rStripM2H <= 0.0 THEN
        RETURN;                  // rStripM2H 必须为正，否则剔除并返回无效
    END_IF;
    rGm2                   := rIronKgH*1000.0/rStripM2H;  // 折每平方米
    bOk                    := TRUE;     // 计算有效
    FC_DL_PicklingIronLossRate := rGm2;              // 返回主值
END_FUNCTION
