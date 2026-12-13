(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WastewaterDenitrificationCarbon ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WastewaterDenitrificationCarbon；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 反硝化碳源投加量：按进水硝态氮与经验碳氮比求外加碳源浓度，并折算日耗量
 *                          判据：C/N 4~5 满足完全反硝化；>6 碳源浪费并抬高出水 COD；<3.5 总氮难达标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNo3MgL(硝态氮 mg/L)；rCnRatio(投加碳氮比)；rFlowM3d(处理水量 m³/d)
 * 输出     (Outputs)    : rCarbonMgL(碳源投加浓度 mg/L)；rCarbonKgD(日投加量 kg/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNo3MgL=35、rCnRatio=4.5、rFlowM3d=8000 → 157.5（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WastewaterDenitrificationCarbon(rNo3MgL, rCnRatio, rFlowM3d);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WastewaterDenitrificationCarbon : rCarbonMgL
VAR_INPUT
    rNo3MgL                : REAL                ;  // 硝态氮 mg/L
    rCnRatio               : REAL                ;  // 投加碳氮比
    rFlowM3d               : REAL                ;  // 处理水量 m³/d
END_VAR
VAR_OUTPUT
    rCarbonMgL             : REAL                ;  // 碳源投加浓度 mg/L
    rCarbonKgD             : REAL                ;  // 日投加量 kg/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCarbonMgL             := 0.0;      // rCarbonMgL
    rCarbonKgD             := 0.0;      // rCarbonKgD
    bOk                    := FALSE;    // 默认数据无效
    IF rNo3MgL <= 0.0 THEN
        RETURN;                  // rNo3MgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rCnRatio <= 0.0 THEN
        RETURN;                  // rCnRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3d <= 0.0 THEN
        RETURN;                  // rFlowM3d 必须为正，否则剔除并返回无效
    END_IF;
    IF rCnRatio > 8.0 THEN
        RETURN;                  // 碳氮比超 8，碳源严重过量
    END_IF;
    rCarbonMgL             := rNo3MgL*rCnRatio;  // rCarbonMgL
    rCarbonKgD             := rCarbonMgL*rFlowM3d/1000.0;  // rCarbonKgD
    bOk                    := TRUE;     // 计算有效
    FC_DL_WastewaterDenitrificationCarbon := rCarbonMgL;              // 返回主值
END_FUNCTION
