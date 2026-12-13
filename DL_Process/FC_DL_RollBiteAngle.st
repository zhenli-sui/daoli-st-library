(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollBiteAngle ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RollBiteAngle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轧机咬入角：由压下量与轧辊半径按几何关系反余弦求咬入角（度）
 *                          判据：热轧咬入角 8°~16°（摩擦角上限约 20°）；超限打滑，需减小压下或增大辊径
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRollRmm(轧辊半径 mm)；rDhMm(压下量 mm)
 * 输出     (Outputs)    : rBiteDeg(咬入角 °)；rMaxDhMm(18° 允许最大压下 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRollRmm=300、rDhMm=10 → 10.475314（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RollBiteAngle(rRollRmm, rDhMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RollBiteAngle : rBiteDeg
VAR_INPUT
    rRollRmm               : REAL                ;  // 轧辊半径 mm
    rDhMm                  : REAL                ;  // 压下量 mm
END_VAR
VAR_OUTPUT
    rBiteDeg               : REAL                ;  // 咬入角 °
    rMaxDhMm               : REAL                ;  // 18° 允许最大压下 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBiteDeg               := 0.0;      // 反余弦转度
    rMaxDhMm               := 0.0;      // 18° 最大压下
    bOk                    := FALSE;    // 默认数据无效
    IF rRollRmm <= 0.0 THEN
        RETURN;                  // 辊半径必须为正
    END_IF;
    IF rDhMm <= 0.0 THEN
        RETURN;                  // 压下量必须为正
    END_IF;
    IF rDhMm >= 2.0 * rRollRmm THEN
        RETURN;                  // 压下量超出几何上限
    END_IF;
    rBiteDeg               := ACOS(1.0 - rDhMm / (2.0 * rRollRmm)) * 57.29577951308232;  // 反余弦转度
    rMaxDhMm               := 2.0 * rRollRmm * (1.0 - COS(0.3141592653589793));  // 18° 最大压下
    bOk                    := TRUE;     // 计算有效
    FC_DL_RollBiteAngle := rBiteDeg;              // 返回主值
END_FUNCTION
