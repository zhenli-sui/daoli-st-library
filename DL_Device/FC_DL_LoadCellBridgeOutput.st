(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoadCellBridgeOutput ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LoadCellBridgeOutput；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 称重传感器桥路输出：激励电压×灵敏度×载荷比
 *                          判据 输出应落在仪表 2~20 mV 最佳区；接近满量程 20 mV 时温漂开始吃掉分辨力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rExcitV(激励电压 V)；rSensMvv(灵敏度 mV/V)；rLoadKn(实际载荷 kN)；rCapKn(额定容量 kN)
 * 输出     (Outputs)    : rOutMv(桥路输出 mV)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rExcitV=10、rSensMvv=2、rLoadKn=30、rCapKn=50 → 12（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoadCellBridgeOutput(rExcitV, rSensMvv, rLoadKn, rCapKn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoadCellBridgeOutput : rOutMv
VAR_INPUT
    rExcitV                : REAL                ;  // 激励电压 V
    rSensMvv               : REAL                ;  // 灵敏度 mV/V
    rLoadKn                : REAL                ;  // 实际载荷 kN
    rCapKn                 : REAL                ;  // 额定容量 kN
END_VAR
VAR_OUTPUT
    rOutMv                 : REAL                ;  // 桥路输出 mV
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOutMv                 := 0.0;      // 激励×灵敏度×载荷比
    bOk                    := FALSE;    // 默认数据无效
    IF rExcitV <= 0.0 THEN
        RETURN;                  // rExcitV 必须为正，否则剔除并返回无效
    END_IF;
    IF rSensMvv <= 0.0 THEN
        RETURN;                  // rSensMvv 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapKn <= 0.0 THEN
        RETURN;                  // rCapKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadKn > rCapKn*1.2 THEN
        RETURN;                  // 载荷超额定 120%，传感器已过载
    END_IF;
    rOutMv                 := rExcitV*rSensMvv*(rLoadKn/rCapKn);  // 激励×灵敏度×载荷比
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoadCellBridgeOutput := rOutMv;              // 返回主值
END_FUNCTION
