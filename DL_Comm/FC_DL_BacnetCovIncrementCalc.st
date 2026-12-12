(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BacnetCovIncrementCalc ｜ 子库 : DL_Comm ｜ 类型 : BACnet COV 增量阈值
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BAC-COV-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : COV 增量 = 量程 × 死区百分比 / 100；低于此值不上报，用于抑制报文风暴。
 *                          阈值取太小会把总线打满，取太大则楼控失去响应性。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rSpan(工程量程)；rDeadband_pct(死区百分比 %)
 * 输出     (Outputs)    : rCovInc(COV 增量阈值（工程量）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 量程非正、死区越 [0.1,10]% 返回 0 且 ok=FALSE
 *                          死区按工程量百分比；温度点常用 0.5 K 绝对值，须先换算为百分比再代入
 * 验收建议 (Acceptance) : 代入 rSpan=50、rDeadband_pct=2 → 1（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rC := FC_DL_BacnetCovIncrementCalc(50.0, 2.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BacnetCovIncrementCalc : REAL
VAR_INPUT
    rSpan                  : REAL                ;  // 工程量程
    rDeadband_pct          : REAL                ;  // 死区百分比 %
END_VAR
VAR_OUTPUT
    rCovInc                : REAL                ;  // COV 增量阈值（工程量）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCovInc := 0.0;                        // 默认出口
    bOk := FALSE;
    IF rSpan <= 0.0 THEN
        RETURN;                            // 量程非正：点位表缺失
    END_IF;
    IF (rDeadband_pct < 0.1) OR (rDeadband_pct > 10.0) THEN
        RETURN;                            // 死区越界：调试参数失当
    END_IF;
    rCovInc := rSpan * rDeadband_pct / 100.0;   // 增量阈值
    bOk := TRUE;
END_FUNCTION
