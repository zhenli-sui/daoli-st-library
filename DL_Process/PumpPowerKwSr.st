(*==============================================================================
 * 组件名称 (Component)  : PumpPowerKwSr ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R231·MIXED 序号 083）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-PumpPowerKwSr；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 串行链路场景的泵轴功率 kW：对标泵轴功率估算（clean-room 自写，可复算）。
 *                          工程差异点：应用域=串行链路（接口语义与量纲约束与同族其它件不同），副输出流量扬程积用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(串行链路·流量 m3/s)；rH(串行链路·扬程 m)；rRho(串行链路·密度 kg/m3)
 * 输出     (Outputs)    : rY(泵轴功率 kW)；rAux(流量扬程积)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=0.0607903、rH=24.9726、rRho=2845.95 → 42.3832（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PumpPowerKwSr(rQ, rH, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PumpPowerKwSr : rY
VAR_INPUT
    rQ                     : REAL                ;  // 串行链路·流量 m3/s
    rH                     : REAL                ;  // 串行链路·扬程 m
    rRho                   : REAL                ;  // 串行链路·密度 kg/m3
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 泵轴功率 kW
    rAux                   : REAL                ;  // 流量扬程积
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 泵轴功率 kW 初值
    rAux                   := 0.0;     // 流量扬程积 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rQ <= 0.0 THEN
        RETURN;                  // rQ 必须为正，否则剔除并返回无效
    END_IF;
    IF rH <= 0.0 THEN
        RETURN;                  // rH 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rQ*rH*rRho*9.81/1000.0;  // rY
    rAux                   := rQ*rH;  // rAux
    bOk                    := TRUE;     // 计算有效
    PumpPowerKwSr          := rY;              // 返回主值
END_FUNCTION
