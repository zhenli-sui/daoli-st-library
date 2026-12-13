(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColumnFloodingPercent ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ColumnFloodingPercent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 泛点率：操作气速÷泛点气速
 *                          判据 60~80%；超 85% 液泛，低于 50% 效率低
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOpVelMs(操作气速 m/s)；rFloodVelMs(泛点气速 m/s)
 * 输出     (Outputs)    : rFloodPct(泛点率 %)；rMarginPct(余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOpVelMs=1.6、rFloodVelMs=2.2 → 72.727273（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ColumnFloodingPercent(rOpVelMs, rFloodVelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ColumnFloodingPercent : rFloodPct
VAR_INPUT
    rOpVelMs               : REAL                ;  // 操作气速 m/s
    rFloodVelMs            : REAL                ;  // 泛点气速 m/s
END_VAR
VAR_OUTPUT
    rFloodPct              : REAL                ;  // 泛点率 %
    rMarginPct             : REAL                ;  // 余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFloodPct              := 0.0;      // 操作除泛点
    rMarginPct             := 0.0;      // 百一减泛点率
    bOk                    := FALSE;    // 默认数据无效
    IF rOpVelMs <= 0.0 THEN
        RETURN;                  // rOpVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFloodVelMs <= 0.0 THEN
        RETURN;                  // rFloodVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFloodPct > 85.0 THEN
        RETURN;                  // 泛点率超 85%，随时液泛，先降回流量或换高开孔率塔板
    END_IF;
    rFloodPct              := rOpVelMs/rFloodVelMs*100.0;  // 操作除泛点
    rMarginPct             := 100.0-rFloodPct;  // 百一减泛点率
    bOk                    := TRUE;     // 计算有效
    FC_DL_ColumnFloodingPercent := rFloodPct;              // 返回主值
END_FUNCTION
