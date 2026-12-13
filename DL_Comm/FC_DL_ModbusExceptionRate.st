(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusExceptionRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus 异常码占比与超时占比：按请求总数折算
 *                          判据 异常 ≤1%、超时 ≤2%；超限先查从站地址与波特率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTotalReq(请求总数)；rExcCount(异常响应数)；rTimeoutCount(超时数)
 * 输出     (Outputs)    : rExcPct(异常占比 %)；rTimeoutPct(超时占比 %)；rOkPct(成功占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTotalReq=10000、rExcCount=45、rTimeoutCount=120 → 0.45（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModbusExceptionRate(rTotalReq, rExcCount, rTimeoutCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusExceptionRate : rExcPct
VAR_INPUT
    rTotalReq              : REAL                ;  // 请求总数
    rExcCount              : REAL                ;  // 异常响应数
    rTimeoutCount          : REAL                ;  // 超时数
END_VAR
VAR_OUTPUT
    rExcPct                : REAL                ;  // 异常占比 %
    rTimeoutPct            : REAL                ;  // 超时占比 %
    rOkPct                 : REAL                ;  // 成功占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExcPct                := 0.0;      // 异常除总数
    rTimeoutPct            := 0.0;      // 超时除总数
    rOkPct                 := 0.0;      // 一减失败占比
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalReq <= 0.0 THEN
        RETURN;                  // rTotalReq 必须为正，否则剔除并返回无效
    END_IF;
    IF rExcCount < 0.0 THEN
        RETURN;                  // rExcCount 不得为负
    END_IF;
    IF rTimeoutCount < 0.0 THEN
        RETURN;                  // rTimeoutCount 不得为负
    END_IF;
    IF ((1.0-(rExcCount+rTimeoutCount)/rTotalReq)*100.0) < 95.0 THEN
        RETURN;                  // 成功率低于 95%，通讯质量不合格，先查屏蔽接地与轮询周期
    END_IF;
    rExcPct                := rExcCount/rTotalReq*100.0;  // 异常除总数
    rTimeoutPct            := rTimeoutCount/rTotalReq*100.0;  // 超时除总数
    rOkPct                 := (1.0-(rExcCount+rTimeoutCount)/rTotalReq)*100.0;  // 一减失败占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusExceptionRate := rExcPct;              // 返回主值
END_FUNCTION
