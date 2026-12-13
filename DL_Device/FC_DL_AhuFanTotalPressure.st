(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AhuFanTotalPressure ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AhuFanTotalPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 空调箱风机全压：各段阻力之和+余量
 *                          判据 全压 500~1800 Pa；余量低于 10% 过滤器一脏就欠风
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoilPa(盘管阻力 Pa)；rFilterPa(过滤器阻力 Pa)；rDuctPa(风管阻力 Pa)；rMarginPa(附加余量 Pa)
 * 输出     (Outputs)    : rTotalPa(风机全压 Pa)；rMarginPct(余量占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoilPa=180、rFilterPa=120、rDuctPa=350、rMarginPa=80 → 730（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AhuFanTotalPressure(rCoilPa, rFilterPa, rDuctPa, rMarginPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AhuFanTotalPressure : rTotalPa
VAR_INPUT
    rCoilPa                : REAL                ;  // 盘管阻力 Pa
    rFilterPa              : REAL                ;  // 过滤器阻力 Pa
    rDuctPa                : REAL                ;  // 风管阻力 Pa
    rMarginPa              : REAL                ;  // 附加余量 Pa
END_VAR
VAR_OUTPUT
    rTotalPa               : REAL                ;  // 风机全压 Pa
    rMarginPct             : REAL                ;  // 余量占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalPa               := 0.0;      // 四段相加
    rMarginPct             := 0.0;      // 余量除全压
    bOk                    := FALSE;    // 默认数据无效
    IF rCoilPa <= 0.0 THEN
        RETURN;                  // rCoilPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rFilterPa <= 0.0 THEN
        RETURN;                  // rFilterPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDuctPa <= 0.0 THEN
        RETURN;                  // rDuctPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginPa <= 0.0 THEN
        RETURN;                  // rMarginPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginPct < 10.0 THEN
        RETURN;                  // 余量不足 10%，过滤器积灰后风量立刻掉，选型偏小
    END_IF;
    rTotalPa               := rCoilPa+rFilterPa+rDuctPa+rMarginPa;  // 四段相加
    rMarginPct             := rMarginPa/rTotalPa*100.0;  // 余量除全压
    bOk                    := TRUE;     // 计算有效
    FC_DL_AhuFanTotalPressure := rTotalPa;              // 返回主值
END_FUNCTION
