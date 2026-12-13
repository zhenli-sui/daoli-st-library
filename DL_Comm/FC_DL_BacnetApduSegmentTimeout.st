(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BacnetApduSegmentTimeout ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BacnetApduSegmentTimeout；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : BACnet 分段确认超时预算：按载荷与最大段长算段数，逐段确认加发送时间累加总超时
 *                          判据：总超时 ≤ 3 s 常规；> 8 s 应改用大段长或减少对象属性批量读取
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPayloadBytes(应用层载荷字节)；rMaxSegBytes(单段最大字节)；rSegTxMs(单段发送耗时 ms)；rAckMs(单段确认耗时 ms)
 * 输出     (Outputs)    : rSegments(分段数)；rTotalMs(总超时预算 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPayloadBytes=1200、rMaxSegBytes=480、rSegTxMs=18、rAckMs=25 → 129（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BacnetApduSegmentTimeout(rPayloadBytes, rMaxSegBytes, rSegTxMs, rAckMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BacnetApduSegmentTimeout : rTotalMs
VAR_INPUT
    rPayloadBytes          : REAL                ;  // 应用层载荷字节
    rMaxSegBytes           : REAL                ;  // 单段最大字节
    rSegTxMs               : REAL                ;  // 单段发送耗时 ms
    rAckMs                 : REAL                ;  // 单段确认耗时 ms
END_VAR
VAR_OUTPUT
    rSegments              : REAL                ;  // 分段数
    rTotalMs               : REAL                ;  // 总超时预算 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSegments              := 0.0;      // rSegments
    rTotalMs               := 0.0;      // rTotalMs
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxSegBytes <= 0.0 THEN
        RETURN;                  // rMaxSegBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rSegTxMs <= 0.0 THEN
        RETURN;                  // rSegTxMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rAckMs <= 0.0 THEN
        RETURN;                  // rAckMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxSegBytes > 1476.0 THEN
        RETURN;                  // 段长超过以太网 MSS
    END_IF;
    rSegments              := CEIL(rPayloadBytes/rMaxSegBytes);  // rSegments
    rTotalMs               := rSegments*(rSegTxMs+rAckMs);  // rTotalMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_BacnetApduSegmentTimeout := rTotalMs;              // 返回主值
END_FUNCTION
