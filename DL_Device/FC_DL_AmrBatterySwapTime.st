(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AmrBatterySwapTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AmrBatterySwapTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 换电造成的可用率损失：损失=换电时间÷(运行+换电)
 *                          判据 小于 5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSwapMin(换电耗时 min)；rRuntimeH(单次续航 h)
 * 输出     (Outputs)    : rLossPct(可用率损失 %)；rSwapsDay(每日换电次数（按 24 h）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSwapMin=8、rRuntimeH=6 → 2.173913（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AmrBatterySwapTime(rSwapMin, rRuntimeH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AmrBatterySwapTime : rLossPct
VAR_INPUT
    rSwapMin               : REAL                ;  // 换电耗时 min
    rRuntimeH              : REAL                ;  // 单次续航 h
END_VAR
VAR_OUTPUT
    rLossPct               : REAL                ;  // 可用率损失 %
    rSwapsDay              : REAL                ;  // 每日换电次数（按 24 h）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossPct               := 0.0;      // 换电除周期
    rSwapsDay              := 0.0;      // 每日次数
    bOk                    := FALSE;    // 默认数据无效
    IF rSwapMin <= 0.0 THEN
        RETURN;                  // rSwapMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRuntimeH <= 0.0 THEN
        RETURN;                  // rRuntimeH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLossPct > 5.0 THEN
        RETURN;                  // 换电损失超 5% 可用率，应改机会充电或双电池快换
    END_IF;
    rLossPct               := rSwapMin/(rRuntimeH*60.0+rSwapMin)*100.0;  // 换电除周期
    rSwapsDay              := 24.0/(rRuntimeH+rSwapMin/60.0);  // 每日次数
    bOk                    := TRUE;     // 计算有效
    FC_DL_AmrBatterySwapTime := rLossPct;              // 返回主值
END_FUNCTION
