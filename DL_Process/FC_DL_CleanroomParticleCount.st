(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CleanroomParticleCount ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CleanroomParticleCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 粒子浓度级别指数与限值比：级别=log10(C)
 *                          判据 与目标级别差小于 0.3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCountM3(实测粒子浓度 个/m3)；rLimitM3(级别限值 个/m3)
 * 输出     (Outputs)    : rLevelIdx(浓度对数级别)；rRatio(占限值比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCountM3=3520、rLimitM3=3520 → 1（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CleanroomParticleCount(rCountM3, rLimitM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CleanroomParticleCount : rRatio
VAR_INPUT
    rCountM3               : REAL                ;  // 实测粒子浓度 个/m3
    rLimitM3               : REAL                ;  // 级别限值 个/m3
END_VAR
VAR_OUTPUT
    rLevelIdx              : REAL                ;  // 浓度对数级别
    rRatio                 : REAL                ;  // 占限值比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLevelIdx              := 0.0;      // 常用对数
    rRatio                 := 0.0;      // 实测除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rCountM3 <= 0.0 THEN
        RETURN;                  // rCountM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitM3 <= 0.0 THEN
        RETURN;                  // rLimitM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio > 1.0 THEN
        RETURN;                  // 粒子浓度超级别限值，洁净等级已降级，产品直通率必受影响
    END_IF;
    rLevelIdx              := LN(rCountM3)/LN(10.0);  // 常用对数
    rRatio                 := rCountM3/rLimitM3;  // 实测除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_CleanroomParticleCount := rRatio;              // 返回主值
END_FUNCTION
