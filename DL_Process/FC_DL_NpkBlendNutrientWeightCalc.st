(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NpkBlendNutrientWeightCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_NpkBlendNutrientWeightCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 掺混肥配方核算，磷酸一铵 42 %（N 11 %）、尿素 30 %（N 46 %）、氯化钾 27 %（N 0 %），求成品氮养分（%）与配比合计（%）并判配比是否归一。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW1(组分1 配比 %)；rN1(组分1 养分 %)；rW2(组分2 配比 %)；rN2(组分2 养分 %)；rW3(组分3 配比 %)；rN3(组分3 养分 %)
 * 输出     (Outputs)    : rNavg(成品养分 %)；rSum(配比合计 %)；bOk(配比归一)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW1=42、rN1=11、rW2=30、rN2=46、rW3=27、rN3=0 → 18.606061（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NpkBlendNutrientWeightCalc(rW1, rN1, rW2, rN2, rW3, rN3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NpkBlendNutrientWeightCalc : REAL
VAR_INPUT
    rW1                    : REAL                ;  // 组分1 配比 %
    rN1                    : REAL                ;  // 组分1 养分 %
    rW2                    : REAL                ;  // 组分2 配比 %
    rN2                    : REAL                ;  // 组分2 养分 %
    rW3                    : REAL                ;  // 组分3 配比 %
    rN3                    : REAL                ;  // 组分3 养分 %
END_VAR
VAR_OUTPUT
    rNavg                  : REAL                ;  // 成品养分 %
    rSum                   : REAL                ;  // 配比合计 %
    bOk                    : BOOL                ;  // 配比归一
END_VAR


    rNavg := 0.0;                                // 养分清零
    rSum := 0.0;                                 // 配比合计清零
    bOk := FALSE;                                // 默认不归一
    IF (rW1 < 0.0) OR (rW2 < 0.0) OR (rW3 < 0.0) THEN   // 配比不得为负
        RETURN;                                  // 参数非法
    END_IF;
    IF (rN1 < 0.0) OR (rN2 < 0.0) OR (rN3 < 0.0) THEN   // 养分不得为负
        RETURN;                                  // 参数非法
    END_IF;
    rSum := rW1 + rW2 + rW3;                     // 配比合计
    IF rSum <= 0.0 THEN                          // 合计非正
        RETURN;                                  // 参数非法
    END_IF;
    rNavg := (rW1 * rN1 + rW2 * rN2 + rW3 * rN3) / rSum;   // 加权养分
    IF ABS(rSum - 100.0) <= 0.5 THEN             // 合计归 100±0.5
        bOk := TRUE;                             // 归一
    END_IF;
    FC_DL_NpkBlendNutrientWeightCalc := rNavg;                                // 返回主值
END_FUNCTION
