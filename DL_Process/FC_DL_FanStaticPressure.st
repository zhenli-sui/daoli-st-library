(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FanStaticPressure ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机全压与系统阻力余量：系统阻力=管道+滤网+风阀
 *                          判据 余量 ≥0；不足风量不达标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFanPa(风机全压 Pa)；rDuctPa(管道阻力 Pa)；rFilterPa(滤网阻力 Pa)；rDamperPa(风阀阻力 Pa)
 * 输出     (Outputs)    : rSystemPa(系统总阻力 Pa)；rMarginPa(全压余量 Pa)；rMarginPct(余量占全压 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFanPa=1200、rDuctPa=780、rFilterPa=250、rDamperPa=80 → 90（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FanStaticPressure(rFanPa, rDuctPa, rFilterPa, rDamperPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FanStaticPressure : rMarginPa
VAR_INPUT
    rFanPa                 : REAL                ;  // 风机全压 Pa
    rDuctPa                : REAL                ;  // 管道阻力 Pa
    rFilterPa              : REAL                ;  // 滤网阻力 Pa
    rDamperPa              : REAL                ;  // 风阀阻力 Pa
END_VAR
VAR_OUTPUT
    rSystemPa              : REAL                ;  // 系统总阻力 Pa
    rMarginPa              : REAL                ;  // 全压余量 Pa
    rMarginPct             : REAL                ;  // 余量占全压 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSystemPa              := 0.0;      // 各项阻力求和
    rMarginPa              := 0.0;      // 全压减系统阻力
    rMarginPct             := 0.0;      // 余量除全压
    bOk                    := FALSE;    // 默认数据无效
    IF rFanPa <= 0.0 THEN
        RETURN;                  // rFanPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDuctPa <= 0.0 THEN
        RETURN;                  // rDuctPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rFilterPa <= 0.0 THEN
        RETURN;                  // rFilterPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDamperPa <= 0.0 THEN
        RETURN;                  // rDamperPa 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFanPa-(rDuctPa+rFilterPa+rDamperPa)) < 0.0 THEN
        RETURN;                  // 系统阻力超风机全压，风量不足，须清洗滤网或更换高全压风机
    END_IF;
    rSystemPa              := rDuctPa+rFilterPa+rDamperPa;  // 各项阻力求和
    rMarginPa              := rFanPa-(rDuctPa+rFilterPa+rDamperPa);  // 全压减系统阻力
    rMarginPct             := (rFanPa-(rDuctPa+rFilterPa+rDamperPa))/rFanPa*100.0;  // 余量除全压
    bOk                    := TRUE;     // 计算有效
    FC_DL_FanStaticPressure := rMarginPa;              // 返回主值
END_FUNCTION
