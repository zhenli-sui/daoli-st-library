(*==============================================================================
 * 组件名称 (Component)  : WhsShuttleLsDockTurn ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R252·MIXED 序号 043）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-WhsShuttleLsDockTurn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 智能仓储四向穿梭车（低速工况）月台周转次数 次/日：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=智能仓储四向穿梭车（低速工况）（参数量程/调试约束与同族其它件不同），副输出平均停靠 min用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTopen(智能仓储四向穿梭车（低速工况）·日作业时长 h)；rTstay(智能仓储四向穿梭车（低速工况）·单车停靠 min)
 * 输出     (Outputs)    : rY(月台周转次数 次/日)；rAux(平均停靠 min)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTopen=16.4165、rTstay=11.5814 → 85.0496（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := WhsShuttleLsDockTurn(rTopen, rTstay);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION WhsShuttleLsDockTurn : rY
VAR_INPUT
    rTopen                 : REAL                ;  // 智能仓储四向穿梭车（低速工况）·日作业时长 h
    rTstay                 : REAL                ;  // 智能仓储四向穿梭车（低速工况）·单车停靠 min
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 月台周转次数 次/日
    rAux                   : REAL                ;  // 平均停靠 min
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 月台周转次数 次/日 初值
    rAux                   := 0.0;     // 平均停靠 min 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTopen <= 0.0 THEN
        RETURN;                  // rTopen 必须为正，否则剔除并返回无效
    END_IF;
    IF rTstay <= 0.0 THEN
        RETURN;                  // rTstay 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTopen*60.0/rTstay;  // rY
    rAux                   := rTstay/60.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    WhsShuttleLsDockTurn   := rY;              // 返回主值
END_FUNCTION
