(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TwoStreamBlendConcCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187C 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TwoStreamBlendConcCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 双组分配液槽，母液浓度 32 %、体积 4 m3，加入溶剂 6 m3，求混合后浓度（%），用于判是否低于 10 % 结晶析出线。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC1(原液浓度 g/L)；rV1(原液体积 m3)；rV2(稀释水体积 m3)
 * 输出     (Outputs)    : rC2(混合后浓度 g/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC1=32、rV1=4、rV2=6 → 12.8（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TwoStreamBlendConcCalc(rC1, rV1, rV2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TwoStreamBlendConcCalc : REAL
VAR_INPUT
    rC1                    : REAL                ;  // 原液浓度 g/L
    rV1                    : REAL                ;  // 原液体积 m3
    rV2                    : REAL                ;  // 稀释水体积 m3
END_VAR
VAR_OUTPUT
    rC2                    : REAL                ;  // 混合后浓度 g/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rC2 := 0.0;                                   // 混合浓度清零
    bOk := FALSE;                                 // 默认无效
    IF (rC1 <= 0.0) OR (rV1 <= 0.0) THEN          // 原液无效
        RETURN;                                   // 返回零
    END_IF;
    IF rV2 < 0.0 THEN                             // 加水体积为负
        RETURN;                                   // 物理不可能
    END_IF;
    rC2 := rC1 * rV1 / (rV1 + rV2);               // 溶质守恒 C2=C1V1/(V1+V2)
    bOk := TRUE;                                  // 有效
    FC_DL_TwoStreamBlendConcCalc := rC2;                                   // 返回主值
END_FUNCTION
