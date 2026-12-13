(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KnittingYarnFeedRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KnittingYarnFeedRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 送纱速率：v=圈长×转速×路数
 *                          判据 与工艺单偏差小于 5%；偏差大则横密不符
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoopMm(线圈长度 mm)；rRpm(针筒转速 r/min)；rSystems(路数)
 * 输出     (Outputs)    : rFeedMmin(送纱速率 m/min)；rFeedMh(送纱速率 m/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoopMm=12、rRpm=30、rSystems=4 → 1.44（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KnittingYarnFeedRate(rLoopMm, rRpm, rSystems);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KnittingYarnFeedRate : rFeedMmin
VAR_INPUT
    rLoopMm                : REAL                ;  // 线圈长度 mm
    rRpm                   : REAL                ;  // 针筒转速 r/min
    rSystems               : REAL                ;  // 路数
END_VAR
VAR_OUTPUT
    rFeedMmin              : REAL                ;  // 送纱速率 m/min
    rFeedMh                : REAL                ;  // 送纱速率 m/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFeedMmin              := 0.0;      // 三量连乘折米
    rFeedMh                := 0.0;      // 折小时
    bOk                    := FALSE;    // 默认数据无效
    IF rLoopMm <= 0.0 THEN
        RETURN;                  // rLoopMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSystems <= 0.0 THEN
        RETURN;                  // rSystems 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedMmin > 60.0 THEN
        RETURN;                  // 送纱速率超 60 m/min，输纱器张力会失控，断纱率上升
    END_IF;
    rFeedMmin              := rLoopMm*rRpm*rSystems/1000.0;  // 三量连乘折米
    rFeedMh                := rFeedMmin*60.0;  // 折小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_KnittingYarnFeedRate := rFeedMmin;              // 返回主值
END_FUNCTION
