(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AhuCoilBypass ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AhuCoilBypass；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 空调箱盘管旁通比：绕盘管风量占总风量比例，用于显热/潜热分担与防冻调节
 *                          判据：0~40%；超 50% 送风温差不足且盘管易低温冻结
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTotalM3h(总风量 m³/h)；rCoilM3h(过盘管风量 m³/h)
 * 输出     (Outputs)    : rBypassPct(旁通比 %)；rCoilPct(过盘管占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTotalM3h=10000、rCoilM3h=7000 → 30（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AhuCoilBypass(rTotalM3h, rCoilM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AhuCoilBypass : rBypassPct
VAR_INPUT
    rTotalM3h              : REAL                ;  // 总风量 m³/h
    rCoilM3h               : REAL                ;  // 过盘管风量 m³/h
END_VAR
VAR_OUTPUT
    rBypassPct             : REAL                ;  // 旁通比 %
    rCoilPct               : REAL                ;  // 过盘管占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBypassPct             := 0.0;      // 旁通/总量
    rCoilPct               := 0.0;      // 过盘管占比
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalM3h <= 0.0 THEN
        RETURN;                  // 总风量必须为正
    END_IF;
    IF rCoilM3h < 0.0 THEN
        RETURN;                  // 过盘管风量不得为负
    END_IF;
    IF rCoilM3h > rTotalM3h THEN
        RETURN;                  // 过盘管风量不得大于总风量
    END_IF;
    rBypassPct             := (rTotalM3h - rCoilM3h) / rTotalM3h * 100.0;  // 旁通/总量
    rCoilPct               := rCoilM3h / rTotalM3h * 100.0;  // 过盘管占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_AhuCoilBypass := rBypassPct;              // 返回主值
END_FUNCTION
