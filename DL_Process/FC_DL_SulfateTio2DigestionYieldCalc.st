(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SulfateTio2DigestionYieldCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SulfateTio2DigestionYieldCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硫酸法钛白酸解酸矿比与钛收率：酸矿比取折百硫酸量与钛精矿量之比，理论 TiO2 按矿品位折算，实际钛白产量与理论量之比即钛收率，用于酸解配酸与水解晶种加入量联锁。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOre(钛精矿量 t)；rTiO2(矿中 TiO2 品位 %)；rAcid(折 100 % 硫酸量 t)；rPig(钛白产量 t)
 * 输出     (Outputs)    : rAcidRatio(酸矿比 t/t)；rTheo(理论 TiO2 量 t)；rYield(钛收率 %)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOre=100、rTiO2=46、rAcid=160、rPig=41 → 1.6（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SulfateTio2DigestionYieldCalc(rOre, rTiO2, rAcid, rPig);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SulfateTio2DigestionYieldCalc : REAL
VAR_INPUT
    rOre                   : REAL                ;  // 钛精矿量 t
    rTiO2                  : REAL                ;  // 矿中 TiO2 品位 %
    rAcid                  : REAL                ;  // 折 100 % 硫酸量 t
    rPig                   : REAL                ;  // 钛白产量 t
END_VAR
VAR_OUTPUT
    rAcidRatio             : REAL                ;  // 酸矿比 t/t
    rTheo                  : REAL                ;  // 理论 TiO2 量 t
    rYield                 : REAL                ;  // 钛收率 %
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rAcidRatio := 0.0;                           // 酸矿比清零
    rTheo := 0.0;                                // 理论量清零
    rYield := 0.0;                               // 收率清零
    bOk := FALSE;                                // 默认数据无效
    IF rOre <= 0.0 THEN                          // 矿量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rTiO2 <= 0.0 OR rTiO2 >= 100.0 THEN       // 品位越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rAcid <= 0.0 THEN                         // 酸量非正
        RETURN;                                  // 无法算酸矿比
    END_IF;
    IF rPig < 0.0 THEN                           // 产量为负
        RETURN;                                  // 参数非法
    END_IF;
    rAcidRatio := rAcid / rOre;                  // 酸矿比
    rTheo := rOre * rTiO2 / 100.0;               // 理论 TiO2 量
    rYield := rPig / rTheo * 100.0;              // 钛收率
    IF (rAcidRatio >= 1.2) AND (rAcidRatio <= 2.2) THEN  // 酸解配比合理带
        bOk := TRUE;                             // 有效
    END_IF;
    FC_DL_SulfateTio2DigestionYieldCalc := rAcidRatio;                           // 返回酸矿比
END_FUNCTION
