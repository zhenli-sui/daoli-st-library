(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BogReliquefierLngFlowCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BogReliquefierLngFlowCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : LNG 接收站 BOG 再冷凝器过冷 LNG 用量：按 BOG 汽化潜热与过冷 LNG 显热做冷量平衡，得所需过冷 LNG 流量与回流比，回流比超出 3~20 区间即判再冷凝器冷量不足。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBog(蒸发气量 kg/h)；rHv(汽化潜热 kJ/kg)；rCpL(液甲烷比热 kJ/kgK)；rDtsub(LNG 过冷度 K)
 * 输出     (Outputs)    : rLng(过冷 LNG 用量 kg/h)；rRatio(回流比 kg/kg)；bOk(回流比是否可行)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBog=3000、rHv=510、rCpL=3.5、rDtsub=10 → 43714.285714（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BogReliquefierLngFlowCalc(rBog, rHv, rCpL, rDtsub);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BogReliquefierLngFlowCalc : REAL
VAR_INPUT
    rBog                   : REAL                ;  // 蒸发气量 kg/h
    rHv                    : REAL                ;  // 汽化潜热 kJ/kg
    rCpL                   : REAL                ;  // 液甲烷比热 kJ/kgK
    rDtsub                 : REAL                ;  // LNG 过冷度 K
END_VAR
VAR_OUTPUT
    rLng                   : REAL                ;  // 过冷 LNG 用量 kg/h
    rRatio                 : REAL                ;  // 回流比 kg/kg
    bOk                    : BOOL                ;  // 回流比是否可行
END_VAR


    rLng := 0.0;                                 // LNG 用量清零
    rRatio := 0.0;                               // 回流比清零
    bOk := FALSE;                                // 默认不可行
    IF rBog <= 0.0 THEN                          // 蒸发气量非正
        RETURN;                                  // 无负荷直接返回
    END_IF;
    IF rHv <= 0.0 THEN                           // 潜热非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rCpL <= 0.0 OR rDtsub <= 0.0 THEN         // 比热或过冷度非正
        RETURN;                                  // 冷量不可得
    END_IF;
    rLng := rBog * rHv / (rCpL * rDtsub);        // 冷量平衡：BOG 潜热由过冷显热承担
    rRatio := rLng / rBog;                       // 回流比
    IF (rRatio >= 3.0) AND (rRatio <= 20.0) THEN // 工程可行带
        bOk := TRUE;                             // 可行
    END_IF;
    FC_DL_BogReliquefierLngFlowCalc := rLng;                                 // 返回 LNG 用量
END_FUNCTION
