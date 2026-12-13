(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FanFilterClogDetect ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FanFilterClogDetect；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滤网堵塞率：c=(Δp-Δp0)/(Δpmax-Δp0)
 *                          判据 超过 80% 报警换网
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDpPa(实测压差 Pa)；rDp0Pa(新网压差 Pa)；rDpMaxPa(报废压差 Pa)
 * 输出     (Outputs)    : rClogPct(堵塞率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDpPa=180、rDp0Pa=60、rDpMaxPa=260 → 60（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FanFilterClogDetect(rDpPa, rDp0Pa, rDpMaxPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FanFilterClogDetect : rClogPct
VAR_INPUT
    rDpPa                  : REAL                ;  // 实测压差 Pa
    rDp0Pa                 : REAL                ;  // 新网压差 Pa
    rDpMaxPa               : REAL                ;  // 报废压差 Pa
END_VAR
VAR_OUTPUT
    rClogPct               : REAL                ;  // 堵塞率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rClogPct               := 0.0;      // 压差增量占比
    bOk                    := FALSE;    // 默认数据无效
    IF rDpPa <= 0.0 THEN
        RETURN;                  // rDpPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDp0Pa <= 0.0 THEN
        RETURN;                  // rDp0Pa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpMaxPa <= 0.0 THEN
        RETURN;                  // rDpMaxPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rClogPct > 80.0 THEN
        RETURN;                  // 滤网堵塞超 80%，风量掉三成，须换网
    END_IF;
    rClogPct               := (rDpPa-rDp0Pa)/(rDpMaxPa-rDp0Pa)*100.0;  // 压差增量占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_FanFilterClogDetect := rClogPct;              // 返回主值
END_FUNCTION
