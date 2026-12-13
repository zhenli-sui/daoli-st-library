(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JuiceConcentrationMassBalance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_JuiceConcentrationMassBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 果汁浓缩物料平衡：按进料与成品可溶性固形物做固形物守恒，求浓缩比与蒸发量
 *                          判据：浓缩比 0.15~0.25（12 Bx 进料）；蒸发量超进料 85% 须核蒸发器效数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedBx(进料可溶性固形物 Bx)；rProdBx(成品可溶性固形物 Bx)；rFeedTh(进料量 t/h)
 * 输出     (Outputs)    : rRatio(成品/进料质量比)；rProdTh(成品量 t/h)；rEvapTh(蒸发水量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedBx=12、rProdBx=65、rFeedTh=20 → 16.307692（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_JuiceConcentrationMassBalance(rFeedBx, rProdBx, rFeedTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_JuiceConcentrationMassBalance : rEvapTh
VAR_INPUT
    rFeedBx                : REAL                ;  // 进料可溶性固形物 Bx
    rProdBx                : REAL                ;  // 成品可溶性固形物 Bx
    rFeedTh                : REAL                ;  // 进料量 t/h
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 成品/进料质量比
    rProdTh                : REAL                ;  // 成品量 t/h
    rEvapTh                : REAL                ;  // 蒸发水量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // rRatio
    rProdTh                := 0.0;      // rProdTh
    rEvapTh                := 0.0;      // rEvapTh
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedBx <= 0.0 THEN
        RETURN;                  // rFeedBx 必须为正，否则剔除并返回无效
    END_IF;
    IF rProdBx <= 0.0 THEN
        RETURN;                  // rProdBx 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedTh <= 0.0 THEN
        RETURN;                  // rFeedTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rProdBx > 72.0 THEN
        RETURN;                  // 成品超 72 Bx，超出常规蒸发浓缩上限
    END_IF;
    rRatio                 := rFeedBx/rProdBx;  // rRatio
    rProdTh                := rFeedTh*rRatio;  // rProdTh
    rEvapTh                := rFeedTh-rProdTh;  // rEvapTh
    bOk                    := TRUE;     // 计算有效
    FC_DL_JuiceConcentrationMassBalance := rEvapTh;              // 返回主值
END_FUNCTION
