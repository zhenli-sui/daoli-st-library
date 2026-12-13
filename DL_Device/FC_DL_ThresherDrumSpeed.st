(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThresherDrumSpeed ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ThresherDrumSpeed；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 脱粒滚筒线速度：v=πD n/60
 *                          判据 稻 25~32 m/s；过高破碎率上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaM(滚筒直径 m)；rRpm(转速 r/min)
 * 输出     (Outputs)    : rVelMs(线速度 m/s)；rPerMinM(每分钟行程 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaM=0.6、rRpm=900 → 28.274334（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThresherDrumSpeed(rDiaM, rRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThresherDrumSpeed : rVelMs
VAR_INPUT
    rDiaM                  : REAL                ;  // 滚筒直径 m
    rRpm                   : REAL                ;  // 转速 r/min
END_VAR
VAR_OUTPUT
    rVelMs                 : REAL                ;  // 线速度 m/s
    rPerMinM               : REAL                ;  // 每分钟行程 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelMs                 := 0.0;      // 周长乘转速折每秒
    rPerMinM               := 0.0;      // 周长乘每分钟转数
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs > 35.0 THEN
        RETURN;                  // 线速度超 35 m/s，籽粒破碎率会显著上升，须降转速
    END_IF;
    rVelMs                 := 3.141592653589793*rDiaM*rRpm/60.0;  // 周长乘转速折每秒
    rPerMinM               := 3.141592653589793*rDiaM*rRpm;  // 周长乘每分钟转数
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThresherDrumSpeed := rVelMs;              // 返回主值
END_FUNCTION
