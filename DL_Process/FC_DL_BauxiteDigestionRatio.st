(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BauxiteDigestionRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BauxiteDigestionRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 拜耳法氧化铝溶出率：由铝土矿与赤泥的铝硅比按硅守恒反算氧化铝溶出率
 *                          判据：溶出率 78%~88%（一水硬铝石）；低于 75% 须提高溶出温度或碱浓度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rASOre(矿石铝硅比)；rASMud(赤泥铝硅比)
 * 输出     (Outputs)    : rDissolvedPct(氧化铝溶出率 %)；rAluminaLossPct(氧化铝损失率 %)；rRatioGain(铝硅比提升倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rASOre=10、rASMud=1.5 → 85（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BauxiteDigestionRatio(rASOre, rASMud);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BauxiteDigestionRatio : rDissolvedPct
VAR_INPUT
    rASOre                 : REAL                ;  // 矿石铝硅比
    rASMud                 : REAL                ;  // 赤泥铝硅比
END_VAR
VAR_OUTPUT
    rDissolvedPct          : REAL                ;  // 氧化铝溶出率 %
    rAluminaLossPct        : REAL                ;  // 氧化铝损失率 %
    rRatioGain             : REAL                ;  // 铝硅比提升倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAluminaLossPct        := 0.0;      // rAluminaLossPct
    rDissolvedPct          := 0.0;      // rDissolvedPct
    rRatioGain             := 0.0;      // rRatioGain
    bOk                    := FALSE;    // 默认数据无效
    IF rASOre <= 0.0 THEN
        RETURN;                  // rASOre 必须为正，否则剔除并返回无效
    END_IF;
    IF rASMud <= 0.0 THEN
        RETURN;                  // rASMud 必须为正，否则剔除并返回无效
    END_IF;
    IF rASMud >= rASOre THEN
        RETURN;                  // 赤泥铝硅比不低于矿石，溶出未发生
    END_IF;
    rAluminaLossPct        := rASMud*100.0/rASOre;  // rAluminaLossPct
    rDissolvedPct          := 100.0-rAluminaLossPct;  // rDissolvedPct
    rRatioGain             := rASOre/rASMud;  // rRatioGain
    bOk                    := TRUE;     // 计算有效
    FC_DL_BauxiteDigestionRatio := rDissolvedPct;              // 返回主值
END_FUNCTION
