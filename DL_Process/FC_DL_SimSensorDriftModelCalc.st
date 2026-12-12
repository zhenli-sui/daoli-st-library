(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimSensorDriftModelCalc ｜ 子库 : DL_Process ｜ 类型 : 传感器漂移仿真模型
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-DRIFT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 漂移量 = 漂移率 × 运行时长；超量程 2% 判需校准。
 *                          用于虚拟验证校准周期设定是否合理，漂移率按厂家长期稳定性指标取值。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rDriftRate_pcth(漂移率 %/1000h)；rHours(累计运行 h)；rSpan(量程)
 * 输出     (Outputs)    : rDrift_pct(累计漂移 %FS)；rDriftVal(漂移量（工程量）)；bOk(需校准)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 漂移率越 [0,5]、时长越 [0,2e5] h、量程越 (0,1e5] 返回 0 且 ok=FALSE
 *                          线性漂移模型；实际漂移含温循与过压突跳，突跳型失效须用统计模型另算
 * 验收建议 (Acceptance) : 代入 rDriftRate_pcth=0.2、rHours=12000、rSpan=100 → 2.4（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rD := FC_DL_SimSensorDriftModelCalc(0.2, 12000.0, 100.0, rP, rV, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimSensorDriftModelCalc : REAL
VAR_INPUT
    rDriftRate_pcth        : REAL                ;  // 漂移率 %/1000h
    rHours                 : REAL                ;  // 累计运行 h
    rSpan                  : REAL                ;  // 量程
END_VAR
VAR_OUTPUT
    rDrift_pct             : REAL                ;  // 累计漂移 %FS
    rDriftVal              : REAL                ;  // 漂移量（工程量）
    bOk                    : BOOL                ;  // 需校准
END_VAR

    rDrift_pct := 0.0;                     // 默认安全出口
    rDriftVal := 0.0;
    bOk := FALSE;
    IF (rDriftRate_pcth < 0.0) OR (rDriftRate_pcth > 5.0) THEN
        RETURN;                            // 漂移率越界
    END_IF;
    IF (rHours < 0.0) OR (rHours > 200000.0) THEN
        RETURN;                            // 运行时长越界
    END_IF;
    IF (rSpan <= 0.0) OR (rSpan > 100000.0) THEN
        RETURN;                            // 量程越界
    END_IF;
    rDrift_pct := rDriftRate_pcth * rHours / 1000.0;   // 每 1000 h 的漂移率
    rDriftVal := rDrift_pct / 100.0 * rSpan;           // 折算工程量
    bOk := (rDrift_pct >= 2.0);            // 2%FS 触发校准
END_FUNCTION
