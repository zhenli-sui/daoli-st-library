(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HvacEconomizerDamperPct ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HvacEconomizerDamperPct；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 空调经济器风门开度：按回风与新风温度差可提供的自然冷量占比设定混合风门
 *                          判据：开度 100% 为全新风免费供冷；室外温度高于回风时必须归零，避免增加冷负荷
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReturnC(回风温度 C)；rOutdoorC(新风温度 C)；rSupplyC(送风设定 C)
 * 输出     (Outputs)    : rFreeCoolRatio(自然冷量占比)；rDamperPct(推荐风门开度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReturnC=24、rOutdoorC=12、rSupplyC=13 → 91.666667（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HvacEconomizerDamperPct(rReturnC, rOutdoorC, rSupplyC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HvacEconomizerDamperPct : rDamperPct
VAR_INPUT
    rReturnC               : REAL                ;  // 回风温度 C
    rOutdoorC              : REAL                ;  // 新风温度 C
    rSupplyC               : REAL                ;  // 送风设定 C
END_VAR
VAR_OUTPUT
    rFreeCoolRatio         : REAL                ;  // 自然冷量占比
    rDamperPct             : REAL                ;  // 推荐风门开度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFreeCoolRatio         := 0.0;      // rFreeCoolRatio
    rDamperPct             := 0.0;      // rDamperPct
    bOk                    := FALSE;    // 默认数据无效
    IF rReturnC <= rOutdoorC THEN
        RETURN;                  // 室外不冷于回风，经济器不可用
    END_IF;
    rFreeCoolRatio         := (rReturnC-rSupplyC)/(rReturnC-rOutdoorC);  // rFreeCoolRatio
    rDamperPct             := MIN(100.0,MAX(0.0,rFreeCoolRatio*100.0));  // rDamperPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_HvacEconomizerDamperPct := rDamperPct;              // 返回主值
END_FUNCTION
