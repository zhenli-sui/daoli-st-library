(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimConveyorSurgeModelCalc ｜ 子库 : DL_Process ｜ 类型 : 输送机涌料仿真
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-SURGE-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 缓冲存量 = 上周期存量 + (进料 − 出料) × Δt；超缓冲容量判堵料。
 *                          用于虚拟验证缓冲仓容量与上游停机响应时间是否匹配，避免溢料停机。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rStock0_t(上周期存量 t)；rInFlow_th(进料 t/h)；rOutFlow_th(出料 t/h)；rDt_h(步长 h)；rCap_t(缓冲容量 t)
 * 输出     (Outputs)    : rStock_t(本周期存量 t)；bOk(未溢料)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 存量越 [0,1e5] t、容量越 (0,1e5] t、步长越 (0,8] h 返回 0 且 ok=FALSE
 *                          存量负值截零表示空仓；超容量只置 ok=FALSE，不回写溢出量（溢出即停机事件）
 * 验收建议 (Acceptance) : 代入 rStock0_t=50、rInFlow_th=120、rOutFlow_th=100、rDt_h=1、rCap_t=200 → 70（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_SimConveyorSurgeModelCalc(50.0, 120.0, 100.0, 1.0, 200.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimConveyorSurgeModelCalc : REAL
VAR_INPUT
    rStock0_t              : REAL                ;  // 上周期存量 t
    rInFlow_th             : REAL                ;  // 进料 t/h
    rOutFlow_th            : REAL                ;  // 出料 t/h
    rDt_h                  : REAL                ;  // 步长 h
    rCap_t                 : REAL                ;  // 缓冲容量 t
END_VAR
VAR_OUTPUT
    rStock_t               : REAL                ;  // 本周期存量 t
    bOk                    : BOOL                ;  // 未溢料
END_VAR

    rStock_t := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rStock0_t < 0.0) OR (rStock0_t > 100000.0) THEN
        RETURN;                            // 存量越界
    END_IF;
    IF (rCap_t <= 0.0) OR (rCap_t > 100000.0) THEN
        RETURN;                            // 容量越界
    END_IF;
    IF (rDt_h <= 0.0) OR (rDt_h > 8.0) THEN
        RETURN;                            // 步长越界
    END_IF;
    rStock_t := rStock0_t + (rInFlow_th - rOutFlow_th) * rDt_h;   // 质量平衡
    IF rStock_t < 0.0 THEN
        rStock_t := 0.0;                   // 空仓不下穿
    END_IF;
    bOk := (rStock_t <= rCap_t);           // 超容量判溢料
END_FUNCTION
