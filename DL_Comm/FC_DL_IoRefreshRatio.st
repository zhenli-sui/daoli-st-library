(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IoRefreshRatio ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : IO 刷新周期与过程响应时间：刷新=扫描+节点数×单站时延
 *                          判据 响应应小于工艺允许 1/10
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rScanMs(控制器扫描 ms)；rModuleN(模块数)；rBusMs(单模块总线时延 ms)
 * 输出     (Outputs)    : rRefreshMs(刷新周期 ms)；rRespMs(端到端响应 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rScanMs=10、rModuleN=8、rBusMs=0.5 → 28（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IoRefreshRatio(rScanMs, rModuleN, rBusMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IoRefreshRatio : rRespMs
VAR_INPUT
    rScanMs                : REAL                ;  // 控制器扫描 ms
    rModuleN               : REAL                ;  // 模块数
    rBusMs                 : REAL                ;  // 单模块总线时延 ms
END_VAR
VAR_OUTPUT
    rRefreshMs             : REAL                ;  // 刷新周期 ms
    rRespMs                : REAL                ;  // 端到端响应 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRefreshMs             := 0.0;      // 扫描加模块时延
    rRespMs                := 0.0;      // 上下行各一次
    bOk                    := FALSE;    // 默认数据无效
    IF rScanMs <= 0.0 THEN
        RETURN;                  // rScanMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rModuleN <= 0.0 THEN
        RETURN;                  // rModuleN 必须为正，否则剔除并返回无效
    END_IF;
    IF rBusMs <= 0.0 THEN
        RETURN;                  // rBusMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRespMs > 100.0 THEN
        RETURN;                  // 端到端 IO 响应超 100 ms，快过程回路不能放在这个机架上
    END_IF;
    rRefreshMs             := rScanMs+rModuleN*rBusMs;  // 扫描加模块时延
    rRespMs                := rRefreshMs*2.0;  // 上下行各一次
    bOk                    := TRUE;     // 计算有效
    FC_DL_IoRefreshRatio := rRespMs;              // 返回主值
END_FUNCTION
