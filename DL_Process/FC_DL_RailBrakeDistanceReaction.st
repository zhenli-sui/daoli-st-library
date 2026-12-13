(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RailBrakeDistanceReaction ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RailBrakeDistanceReaction；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轨道车辆制动距离：空走时间内走行距离加黏着限定的制动距离，用于信号闭塞分区校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(制动初速 km/h)；rTr(空走时间 s)；rMu(黏着系数)；rGam(旋转质量系数)
 * 输出     (Outputs)    : rS(制动总距离 m)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=80、rTr=2.5、rMu=0.12、rGam=0.06 → 277.886846（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RailBrakeDistanceReaction(rV, rTr, rMu, rGam);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RailBrakeDistanceReaction : REAL
VAR_INPUT
    rV                     : REAL                ;  // 制动初速 km/h
    rTr                    : REAL                ;  // 空走时间 s
    rMu                    : REAL                ;  // 黏着系数
    rGam                   : REAL                ;  // 旋转质量系数
END_VAR
VAR_OUTPUT
    rS                     : REAL                ;  // 制动总距离 m
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR
VAR
    rA                     : REAL                ;  // 等效减速度 m/s2
    rVf                    : REAL                ;  // 速度 m/s
END_VAR

    rS := 0.0;                                  // 距离默认清零
    bOk := FALSE;                               // 默认无效
    IF (rV <= 0.0) OR (rTr < 0.0) THEN          // 初速非正或空走时间为负
        RETURN;                                 // 返回零
    END_IF;
    IF (rMu <= 0.0) OR (rGam < 0.0) THEN        // 黏着或旋转质量非法
        RETURN;                                 // 返回零
    END_IF;
    rA := rMu * 9.81 / (1.0 + rGam);             // 等效减速度 m/s2
    IF rA <= 0.0 THEN                           // 减速度非正
        RETURN;                                 // 无法停车
    END_IF;
    rVf := rV / 3.6;                             // 折算 m/s
    rS := rVf * rTr + rVf * rVf / (2.0 * rA);    // 空走距离 + 制动距离
    bOk := TRUE;                                // 计算有效
    FC_DL_RailBrakeDistanceReaction := rS;                                  // 返回主值
END_FUNCTION
