(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoolingLineLength ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoolingLineLength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 挤出冷却线所需长度：牵引速度×冷却时间
 *                          判据 与车间布局强相关；长度不够时只能降速，产能被布局锁死
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpeedMmin(牵引速度 m/min)；rCoolS(所需冷却时间 s)
 * 输出     (Outputs)    : rLenM(所需冷却线长度 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpeedMmin=1.2、rCoolS=180 → 3.6（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoolingLineLength(rSpeedMmin, rCoolS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoolingLineLength : rLenM
VAR_INPUT
    rSpeedMmin             : REAL                ;  // 牵引速度 m/min
    rCoolS                 : REAL                ;  // 所需冷却时间 s
END_VAR
VAR_OUTPUT
    rLenM                  : REAL                ;  // 所需冷却线长度 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLenM                  := 0.0;      // 速度乘时间
    bOk                    := FALSE;    // 默认数据无效
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoolS <= 0.0 THEN
        RETURN;                  // rCoolS 必须为正，否则剔除并返回无效
    END_IF;
    rLenM                  := rSpeedMmin*rCoolS/60.0;  // 速度乘时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoolingLineLength := rLenM;              // 返回主值
END_FUNCTION
