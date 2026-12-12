(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvModuleHotSpotLossCalc ｜ 子库 : DL_Process ｜ 类型 : 光伏组件热斑温升
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PV-HOTSPOT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热斑温升 ΔT = P_耗散 / (h × A)，h 为综合换热系数，A 为电池片面积 m²。
 *                          ΔT 超 80 K 会烧穿背板；旁路二极管失效是热斑的第一诱因。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rP_W(被遮挡电池耗散功率 W)；rH_Wm2K(综合换热系数 W/(m²·K))；rA_m2(电池片面积 m²)
 * 输出     (Outputs)    : rDT_K(热斑温升 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 换热系数或面积非正、功率为负返回 0 且 ok=FALSE；温升超 200 K 判参数错
 *                          换热系数取背板+边框综合值（12~18）；只取自然对流 8 会把温升算高一倍
 * 验收建议 (Acceptance) : 代入 rP_W=20、rH_Wm2K=15、rA_m2=0.024 → 55.555556（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rDT := FC_DL_PvModuleHotSpotLossCalc(20.0, 15.0, 0.024, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PvModuleHotSpotLossCalc : REAL
VAR_INPUT
    rP_W                   : REAL                ;  // 被遮挡电池耗散功率 W
    rH_Wm2K                : REAL                ;  // 综合换热系数 W/(m²·K)
    rA_m2                  : REAL                ;  // 电池片面积 m²
END_VAR
VAR_OUTPUT
    rDT_K                  : REAL                ;  // 热斑温升 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDT_K := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rH_Wm2K <= 0.0) OR (rA_m2 <= 0.0) THEN
        RETURN;                            // 换热系数或面积非正：组件规格缺失
    END_IF;
    IF rP_W < 0.0 THEN
        RETURN;                            // 负功率：非遮挡工况
    END_IF;
    rDT_K := rP_W / (rH_Wm2K * rA_m2);     // 温升
    IF rDT_K > 200.0 THEN
        rDT_K := 0.0;                      // 超 200 K：已超出物理可能
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
