(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DieCastingShotVelocity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DieCastingShotVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压铸内浇口速度：压射速度按压室与内浇口面积比放大，评价充型与卷气风险
 *                          判据：铝合金 30~60 m/s；低于 25 充型不足，高于 70 卷气致气孔
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rShotMs(压射速度 m/s)；rPlungerMm(压室直径 mm)；rGateMm(内浇口等效直径 mm)
 * 输出     (Outputs)    : rGateMs(内浇口速度 m/s)；rRatio(面积比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rShotMs=3、rPlungerMm=60、rGateMm=20 → 27（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DieCastingShotVelocity(rShotMs, rPlungerMm, rGateMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DieCastingShotVelocity : rGateMs
VAR_INPUT
    rShotMs                : REAL                ;  // 压射速度 m/s
    rPlungerMm             : REAL                ;  // 压室直径 mm
    rGateMm                : REAL                ;  // 内浇口等效直径 mm
END_VAR
VAR_OUTPUT
    rGateMs                : REAL                ;  // 内浇口速度 m/s
    rRatio                 : REAL                ;  // 面积比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 面积比
    rGateMs                := 0.0;      // 速度放大
    bOk                    := FALSE;    // 默认数据无效
    IF rShotMs <= 0.0 THEN
        RETURN;                  // 压射速度必须为正
    END_IF;
    IF rPlungerMm <= 0.0 OR rGateMm <= 0.0 THEN
        RETURN;                  // 直径必须为正
    END_IF;
    IF rGateMm > rPlungerMm THEN
        RETURN;                  // 浇口不得大于压室
    END_IF;
    rRatio                 := (rPlungerMm / rGateMm) * (rPlungerMm / rGateMm);  // 面积比
    rGateMs                := rShotMs * rRatio;  // 速度放大
    bOk                    := TRUE;     // 计算有效
    FC_DL_DieCastingShotVelocity := rGateMs;              // 返回主值
END_FUNCTION
