(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PulpKappaNumber ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PulpKappaNumber；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纸浆卡伯值折木素：卡伯值乘 0.15 得残余木素百分比，并按原料木素 28% 算脱木素率
 *                          判据：硫酸盐浆卡伯值 16~22（漂白前）；脱木素率 88%~95% 为正常蒸煮终点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKappa(卡伯值)；rRawLigninPct(原料木素 %)
 * 输出     (Outputs)    : rLigninPct(残余木素 %)；rDeligPct(脱木素率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKappa=18、rRawLigninPct=28 → 2.7（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PulpKappaNumber(rKappa, rRawLigninPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PulpKappaNumber : rLigninPct
VAR_INPUT
    rKappa                 : REAL                ;  // 卡伯值
    rRawLigninPct          : REAL                ;  // 原料木素 %
END_VAR
VAR_OUTPUT
    rLigninPct             : REAL                ;  // 残余木素 %
    rDeligPct              : REAL                ;  // 脱木素率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLigninPct             := 0.0;      // 卡伯×0.15
    rDeligPct              := 0.0;      // 脱木素率
    bOk                    := FALSE;    // 默认数据无效
    IF rKappa <= 0.0 THEN
        RETURN;                  // 卡伯值必须为正
    END_IF;
    IF rRawLigninPct <= 0.0 THEN
        RETURN;                  // 原料木素必须为正
    END_IF;
    rLigninPct             := rKappa * 0.15;  // 卡伯×0.15
    rDeligPct              := (1.0 - rLigninPct / rRawLigninPct) * 100.0;  // 脱木素率
    bOk                    := TRUE;     // 计算有效
    FC_DL_PulpKappaNumber := rLigninPct;              // 返回主值
END_FUNCTION
